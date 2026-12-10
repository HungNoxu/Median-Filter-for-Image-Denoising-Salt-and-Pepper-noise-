# Bộ lọc trung vị 3×3 trên FPGA (Verilog)

Bộ lọc trung vị (median filter) 3×3 dạng **pipeline hoàn toàn**, dùng để khử nhiễu muối tiêu (salt & pepper) trên ảnh xám 8-bit. Thiết kế viết bằng Verilog-2001, tổng hợp bằng **Quartus II 13.0 SP1** cho **Cyclone II EP2C35F672C6** và mô phỏng bằng **ModelSim-Altera**.

| | |
|---|---|
| Thông lượng | 1 pixel / chu kỳ clock |
| Độ trễ | 10 chu kỳ |
| Số bộ so sánh | 21 bộ so sánh 8-bit (7 khối sắp xếp 3 phần tử) |
| Fmax (slow model) | 281,45 MHz (restricted: 235,07 MHz) |
| Tài nguyên | 393 LE (≈1% EP2C35) |
| Kiểm chứng | Ảnh 256×256 nhiễu 5%: 64.516/64.516 pixel đầu ra khớp với median tính bằng Python |

## Thuật toán

Với cửa sổ 3×3 quanh pixel cần lọc:

```
d1 d2 d3
d4 d5 d6
d7 d8 d9
```

Thay vì sắp xếp cả 9 giá trị, thiết kế dùng cách sắp xếp theo hàng rồi theo cột, chỉ cần 7 lần sắp xếp 3 phần tử:

1. **Sắp xếp từng hàng** `{d1,d2,d3}`, `{d4,d5,d6}`, `{d7,d8,d9}` → mỗi hàng cho ra `(min, med, max)`.
2. **Sắp xếp theo cột**: nhóm 3 giá trị `min`, nhóm 3 giá trị `med`, nhóm 3 giá trị `max`.
3. **Trung vị** = trung vị của 3 giá trị: *max của nhóm min*, *med của nhóm med*, *min của nhóm max*.

```mermaid
flowchart LR
    subgraph B1["Bước 1: sắp xếp hàng"]
        s1["s1<br/>d1 d2 d3"]
        s2["s2<br/>d4 d5 d6"]
        s3["s3_inst<br/>d7 d8 d9"]
    end
    subgraph B2["Bước 2: sắp xếp cột"]
        s4["s4<br/>3 × min"]
        s5["s5<br/>3 × med"]
        s6["s6<br/>3 × max"]
    end
    s1 & s2 & s3 -- min --> s4
    s1 & s2 & s3 -- med --> s5
    s1 & s2 & s3 -- max --> s6
    s4 -- max --> s7["s7<br/>Bước 3"]
    s5 -- med --> s7
    s6 -- min --> s7
    s7 -- med --> OUT(["thanh ghi ra o"])
```

## Kiến trúc phần cứng

### `s3_pipe`: sắp xếp 3 phần tử, 3 tầng pipeline

| Tầng | Xử lý |
|---|---|
| 1 | So sánh `i1`, `i2` → `min(i1,i2)`, `max(i1,i2)`; làm trễ `i3` |
| 2 | So sánh `min(i1,i2)` với `i3` → giá trị nhỏ nhất `mi`; giữ lại giá trị còn lại và `max(i1,i2)` |
| 3 | So sánh hai giá trị còn lại → `md` (trung vị) và `ma` (lớn nhất) |

Mỗi tầng chỉ có một bộ so sánh 8-bit giữa hai thanh ghi nên đường tới hạn ngắn.

### `med_filter`: module top

| Cổng | Hướng | Độ rộng | Mô tả |
|---|---|---|---|
| `clk` | vào | 1 | Clock |
| `d1` … `d9` | vào | 8 | 9 pixel của cửa sổ 3×3 (theo thứ tự hàng) |
| `o` | ra | 8 | Pixel đã lọc, trễ 10 chu kỳ so với đầu vào |

Độ trễ: 3 chu kỳ (`s1`–`s3`) + 3 (`s4`–`s6`) + 3 (`s7`) + 1 (thanh ghi ra) = **10 chu kỳ**. Mỗi chu kỳ nhận một cửa sổ mới và trả ra một pixel. Module không có tín hiệu reset hay `valid`; testbench tự theo dõi dữ liệu hợp lệ bằng một thanh ghi dịch 10 bit.

## Cấu trúc thư mục

```
.
├── med_filter.v      # RTL: s3_pipe + med_filter (top)
├── tb_med_filter.v   # Testbench: đọc ảnh hex, ghi ảnh đã lọc
├── med_filter.qpf    # Quartus project
└── med_filter.qsf    # Cài đặt Quartus (device, danh sách file, NativeLink ModelSim)
```

`db/`, `incremental_db/` và `output_files/` là thư mục Quartus và ModelSim tự sinh khi biên dịch và mô phỏng.

## Mô phỏng

### 1. Tạo ảnh nhiễu đầu vào (Python + Pillow)

Testbench đọc file `img.txt`: 65.536 dòng, mỗi dòng là một pixel dạng hex 2 ký tự, theo thứ tự từng hàng của ảnh xám 256×256.

```python
from PIL import Image
import random

img = Image.open("input.png").convert("L").resize((256, 256))
noisy = []
for p in img.tobytes():      # mỗi byte = 1 pixel xám
    r = random.random()
    noisy.append(0 if r < 0.025 else 255 if r < 0.05 else p)  # 5% muối tiêu

out = Image.new("L", (256, 256))
out.putdata(noisy)
out.save("noisy.png")

with open("img.txt", "w") as f:
    f.writelines(f"{p:02x}\n" for p in noisy)
```

### 2. Sửa đường dẫn trong testbench

Đường dẫn file vào/ra đang được ghi cố định ở dòng 32–33 của `tb_med_filter.v`:

```verilog
file_out = $fopen("D:/python/saltpepper/denoised_image.txt");
$readmemh("D:/python/saltpepper/img.txt", img);
```

Đổi thành đường dẫn trên máy bạn (hoặc chỉ để tên file nếu `img.txt` nằm trong thư mục chạy mô phỏng).

### 3. Chạy mô phỏng

**Cách 1: trong Quartus.** Mở `med_filter.qpf`, chọn *Tools → Run Simulation Tool → RTL Simulation*. Project đã cấu hình sẵn NativeLink với testbench `tb_med_filter`.

**Cách 2: dùng ModelSim ở chế độ dòng lệnh**

```
vlib work
vlog med_filter.v tb_med_filter.v
vsim -c tb_med_filter -do "run -all; quit -f"
```

Khi chạy xong, console in `>>> MO PHONG HOAN TAT! <<<`.

Testbench đưa vào cửa sổ 3×3 của mọi pixel bên trong ảnh (hàng và cột từ 1 đến 254), mỗi chu kỳ một cửa sổ. Kết quả là ảnh **254×254** (bỏ viền 1 pixel), ghi vào `denoised_image.txt`.

### 4. Chuyển kết quả về ảnh

```python
from PIL import Image

with open("denoised_image.txt") as f:
    px = [int(line, 16) for line in f if line.strip()]
img = Image.new("L", (254, 254))
img.putdata(px)
img.save("denoised.png")
```

## Kết quả tổng hợp

Quartus II 13.0 SP1, Cyclone II EP2C35F672C6:

| Tài nguyên | Sử dụng |
|---|---|
| Logic elements | 393 / 33.216 (1%) |
| Combinational functions | 297 |
| Thanh ghi | 356 |
| Memory bits | 48 (Quartus tự chuyển một phần chuỗi thanh ghi trễ thành `altshift_taps`) |
| Pin | 81 / 475 (72 vào + 8 ra + `clk`) |
| Fmax (slow model) | 281,45 MHz (restricted: 235,07 MHz) |

> **Về timing:** project chưa có file `.sdc`, nên TimeQuest mặc định clock 1 ns (1 GHz) và báo slack âm. Đó là do thiếu ràng buộc chứ không phải lỗi thiết kế. Để báo cáo phản ánh đúng tần số mục tiêu, thêm file `med_filter.sdc` vào project, ví dụ với clock 200 MHz:
>
> ```tcl
> create_clock -name clk -period 5.000 [get_ports clk]
> ```

## Hạn chế và hướng phát triển

- Module nhận cả 9 pixel cùng lúc. Để chạy với luồng pixel nối tiếp (camera, VGA…), cần thêm **line buffer** 2 dòng để tạo cửa sổ 3×3.
- Chưa xử lý viền ảnh (ảnh ra nhỏ hơn ảnh vào 2 pixel mỗi chiều).
- Chưa có tín hiệu `reset` và `valid` trong RTL.
- Đường dẫn file trong testbench là đường dẫn tuyệt đối.
