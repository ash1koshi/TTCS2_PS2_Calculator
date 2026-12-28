# TTCS2 – PS/2 Calculator

Thiết kế máy tính nhập từ bàn phím PS/2 và hiển thị kết quả trên màn hình VGA bằng FPGA **Digilent Arty A7-35T**.

- **Sinh viên:** Nguyễn Chung Kiên – DT070129
- **Đề tài:** 45 – PS/2 Calculator (máy tính nhập từ bàn phím)
- **Công cụ:** Vivado 2022.2, VHDL
- **FPGA:** xc7a35ticsg324-1L, clock hệ thống 100 MHz

## Chức năng

- Nhập chữ số từ bàn phím PS/2, xử lý mã quét Set 2.
- Thực hiện cộng, trừ, nhân, chia số nguyên có dấu (phép chia lấy thương nguyên).
- Hỗ trợ giá trị từ −99.999.999 đến 99.999.999.
- Enter hoặc = để tính, Esc để xóa dữ liệu, Backspace để xóa chữ số cuối.
- Phát hiện chia cho 0 và vượt giới hạn giá trị.
- Hiển thị biểu thức, kết quả và trạng thái trên VGA 640 × 480, RGB444.

## Cấu trúc repository

```text
TTCS2_PS2_Calculator/
├── src/                     # Mã nguồn VHDL
│   ├── calculator_top.vhd    # Top của hệ thống chính
│   ├── ps2_rx.vhd
│   ├── key_decoder.vhd
│   ├── calculator.vhd
│   ├── binary_to_bcd.vhd
│   ├── vga_sync.vhd
│   ├── font_rom.vhd
│   ├── vga_display.vhd
│   ├── ps2_top.vhd          # Top kiểm tra bàn phím
│   └── vga_test.vhd         # Top kiểm tra VGA
├── sim/                     # 8 testbench
├── Constraints/
│   └── calculator_top.xdc
└── README.md
```

### Luồng xử lý

```text
PS/2 → ps2_rx → key_decoder → calculator
                                    │
                              binary_to_bcd (×3)
                                    │
                        vga_display ↔ font_rom
                         ↑       │
                     vga_sync    RGB
                         │       │
                    HSYNC/VSYNC  │
                         └───→ VGA
```

## Kết nối phần cứng

Thiết bị: Arty A7-35T, bàn phím PS/2, ổ cắm PS/2, mạch chuyển mức logic BSS138 và Pmod VGA.

| Tín hiệu | Kết nối |
|---|---|
| DATA | PS/2 DATA → B0/A0 → JA1 (G13) |
| CLK | PS/2 CLK → B1/A1 → JA2 (B11) |
| Nguồn bàn phím, VCCB | J7 5 V |
| VCCA | 3,3 V |
| GND | Nối chung giữa bàn phím, mạch chuyển mức và FPGA |
| Pmod VGA J1 | JB |
| Pmod VGA J2 | JC |
| Reset | BTN0 (D9) |

Chỉ đưa mức logic 3,3 V vào các chân FPGA; sử dụng mạch chuyển mức cho tín hiệu PS/2 phía 5 V. Kiểm tra hướng cắm Pmod và chân nguồn trước khi cấp điện.

## Chạy project trên Vivado

1. Tải mã nguồn nhánh `main` bằng **Code → Download ZIP**, giải nén.
2. Tạo RTL Project, chọn board **Arty A7-35T** hoặc part `xc7a35ticsg324-1L`.
3. Thêm các file VHDL trong `src/` vào Design Sources.
4. Thêm `Constraints/calculator_top.xdc` vào Constraints.
5. Chọn `calculator_top` làm **Set as Top**. Hai file `ps2_top.vhd` và `vga_test.vhd` chỉ phục vụ kiểm tra từng ngoại vi, không phải top chính.
6. Chạy **Run Synthesis → Run Implementation → Generate Bitstream**.
7. Mở **Hardware Manager → Open Target → Auto Connect → Program Device**, chọn bitstream của `calculator_top`.

Nếu dùng gói project trong Release, giải nén và mở file `.xpr` bên trong nếu có. Kiểm tra lại top và XDC trước khi tạo bitstream.

## Mô phỏng

Thêm các file trong `sim/` vào Simulation Sources. Chọn testbench cần kiểm tra làm simulation top, chạy Behavioral Simulation, sau đó dùng `run all` trong Tcl Console để chạy hết các ca thử (dừng khi testbench hoàn tất).

| Testbench | Nội dung |
|---|---|
| `tb_ps2` | Nhận mã quét bàn phím |
| `tb_key_decoder` | Giải mã phím, nhấn/nhả phím |
| `tb_calculator` | Phép toán, chỉnh sửa và trạng thái lỗi |
| `tb_binary_to_bcd` | Chuyển nhị phân sang BCD và dấu |
| `tb_font_rom` | Tra mẫu điểm ảnh ký tự |
| `tb_vga_sync` | Đồng bộ và tọa độ VGA |
| `tb_vga_display` | Ký tự, màu sắc và giao diện |
| `tb_calculator_top` | Kiểm tra luồng dữ liệu từ PS/2 đến VGA |

### Một số trường hợp thử

| Thao tác | Kết quả mong đợi |
|---|---|
| 99 + 99 | 198 |
| 987 − 123 | 864 |
| 12 − 36 | −24 |
| 25 × 12 | 300 |
| 10 ÷ 3 | 3 |
| 10 ÷ 0 | DIV BY ZERO |
| Nhập vượt tám chữ số | OVERFLOW |
| Esc | Xóa biểu thức/trạng thái lỗi |

Lưu ý: Nội dung chữ của các thông báo phụ thuộc vào mẫu ký tự trong `font_rom.vhd`. Sau khi cập nhật ROM, cần tạo lại bitstream và kiểm tra lại trên kit.

## Minh chứng và tài liệu

- [Release v1.0 – Video demo và gói project](https://github.com/ash1koshi/TTCS2_PS2_Calculator/releases/tag/v1.0)
  - `ps2.1.MOV`, `ps2.2.MOV`, `ps2.3.MOV`
  - `PS2_Calculator.hw.zip`
- [Báo cáo TTCS2 (PDF)](report/TTCS2_DT070129_Rut_gon.pdf)

**Lưu ý:** Để tải mã nguồn cập nhật, sử dụng **Code → Download ZIP** trên nhánh `main`. Hai mục Source code tự sinh của Release v1.0 tương ứng với tag cũ, không chứa commit bổ sung mã nguồn sau khi phát hành.

## Tài liệu tham khảo

- [Digilent Arty A7-35 Master XDC](https://github.com/Digilent/digilent-xdc/blob/master/Arty-A7-35-Master.xdc)
- [Digilent Pmod VGA Reference Manual](https://digilent.com/reference/_media/reference/pmod/pmodvga/pmodvga_rm.pdf)
- [AMD Vivado Design Suite – Logic Simulation (UG900)](https://docs.amd.com/r/2022.2-English/ug900-vivado-logic-simulation/Logic-Simulation-Overview)
- [AMD Vivado Design Suite – Design Analysis and Closure Techniques (UG906)](https://docs.amd.com/r/2022.2-English/ug906-vivado-design-analysis)

