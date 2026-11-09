# GIẢI THÍCH ĐẶC TẢ BÀI TẬP LỚN — CHECKERS BẰNG MARS MIPS ASSEMBLY

**Học phần:** Computer Architecture Lab (CO2008)  
**Đơn vị:** Khoa Khoa học và Kỹ thuật Máy tính, Trường Đại học Bách khoa — ĐHQG-HCM  
**Tài liệu gốc:** `CA_Assignment(1).pdf` (16 trang, gồm trang bìa và mục lục)  
**Đề tài:** *Checkers boardgame with MARS MIPS Assembly*

> **Phạm vi bản giải thích:** Các mục I–VI được diễn giải từ tài liệu gốc. Mục VII–VIII là gợi ý thực hiện và checklist, không phải yêu cầu bổ sung của giảng viên. Khi có khác biệt giữa cách nói thông thường về cờ đam và tài liệu đề bài, ưu tiên quy tắc ghi trong tài liệu.

---

## I. Tổng quan đề bài

### 1. Mục tiêu

Nhóm sinh viên phải lập trình trò chơi **English Checkers (cờ đam Anh)** bằng **MIPS Assembly**, chạy trong **MARS**. Trò chơi phục vụ **hai người chơi**, thay phiên nhập nước đi qua terminal. Chương trình phải quản lý trạng thái bàn cờ, kiểm tra tính hợp lệ của nước đi, xử lý ăn quân và phong cấp, đồng thời thông báo kết quả khi thỏa điều kiện thắng tối thiểu.

Đề **không yêu cầu giao diện đồ họa** và **không yêu cầu máy tính tự chơi (AI)**.

### 2. Các chức năng chính

| Chức năng | Nội dung |
|---|---|
| Khởi tạo | Tạo bàn cờ 8×8 với 12 quân mỗi bên |
| Hiển thị | In bàn cờ hiện tại lên terminal ở mỗi lượt |
| Nhập liệu | Nhập số ô xuất phát và số ô đích |
| Kiểm tra | Từ chối nước đi không hợp lệ; cho nhập lại |
| Di chuyển | Cập nhật vị trí quân theo luật |
| Ăn quân | Nhảy qua quân đối phương và xóa quân bị ăn |
| Ăn liên tiếp | Bắt buộc tiếp tục ăn nếu đã ăn và còn khả năng ăn tiếp |
| Phong cấp | Nâng Pawn thành King khi đến hàng cuối |
| Đổi lượt | Black đi trước, hai bên thay phiên |
| Kết thúc | Tối thiểu phát hiện đối phương không còn quân để tuyên bố thắng |

---

## II. Luật chơi cần lập trình

*Dựa trên mục 1.2, trang nội dung 2–7 của tài liệu gốc.*

### 1. Cấu trúc bàn cờ và thiết lập ban đầu

- Bàn cờ có **8 hàng × 8 cột = 64 ô**.
- Chỉ **32 ô màu tối** được phép sử dụng; các ô còn lại không thể đứng hoặc di chuyển vào.
- Mỗi bên có **12 quân thường (Pawn)**, bố trí trên ba hàng gần phía mình.
- Hai bên là **Black (đen)** và **Red (đỏ)**.
- **Black đi trước**, sau đó luân phiên.

### 2. Di chuyển quân thường (Pawn)

Ở nước đi thông thường, Pawn:

1. Đi **chéo về phía trước** (hướng đến hàng cuối phía đối phương).
2. Mỗi lần chỉ đi **một ô chéo**.
3. Chỉ được đi vào **ô đích trống**.
4. Không được đi ngang, đi thẳng hoặc đi lùi trong nước đi thường.

**Ví dụ:** Quân Black ở hàng 6, cột 3 có thể đi tới hàng 5, cột 2 hoặc hàng 5, cột 4 nếu các ô hợp lệ đó đang trống.

### 3. Ăn quân (Capture)

Một quân có thể ăn quân đối phương khi:

1. Ở vị trí chéo liền kề **phía được phép ăn** có một quân của đối phương.
2. Ô ngay phía sau quân đó, trên cùng đường chéo, **đang trống**.
3. Quân đang đi nhảy qua quân đối phương, đáp xuống ô trống phía sau.

Sau khi ăn, chương trình phải:

- Chuyển quân thực hiện nước ăn đến ô đích.
- Xóa quân đối phương bị nhảy qua khỏi bàn cờ.
- Cập nhật trạng thái bàn cờ.

Pawn thông thường ăn theo hướng tiến; King có thể ăn cả hướng tiến và hướng lùi.

### 4. Ăn liên tiếp (Chain Capture)

Nếu sau một nước ăn, **chính quân vừa ăn** có thể tiếp tục ăn quân đối phương từ vị trí mới, người chơi phải thực hiện tiếp. Chuỗi ăn không có giới hạn số lần nhảy cố định.

**Phân biệt hai luật quan trọng:**

| Quy tắc | Bản tối thiểu trong đề |
|---|---|
| Nếu có cơ hội ăn quân ngay từ đầu lượt, bắt buộc phải chọn ăn thay vì đi thường | **Không bắt buộc** (đề cho phép bỏ qua luật này) |
| Khi đã thực hiện một nước ăn, nếu có thể ăn tiếp thì phải tiếp tục | **Bắt buộc** |

**Hệ quả khi lập trình:** Sau khi người chơi vừa ăn, cần kiểm tra các nước ăn mới của **cùng quân đó**. Nếu có, chương trình chỉ hỏi **ô đích tiếp theo**, không cho chọn quân xuất phát mới và không đổi lượt. Chỉ được đổi lượt khi chuỗi ăn kết thúc.

### 5. Phong cấp King (Promotion)

- Khi Pawn đi đến **hàng cuối phía đối phương**, nó được nâng thành **King**.
- King có thể di chuyển/ăn quân theo đường chéo **cả về trước lẫn về sau**.
- **King không được đi xa tùy ý** trong luật English Checkers được mô tả: nước thường vẫn một ô chéo, nước ăn vẫn nhảy qua một quân liền kề đến ô phía sau.
- **Đặc thù của đề:** Nếu Pawn đến hàng cuối bằng một nước ăn, nó được phong King **ngay lập tức** và có thể tiếp tục chuỗi ăn ngược hướng nếu có cơ hội.

Đây là tình huống cần kiểm thử riêng, vì sau khi phong cấp tập hướng di chuyển/ăn quân thay đổi ngay trong cùng lượt.

### 6. Điều kiện chiến thắng

Người chơi thắng khi đối phương không còn bất kỳ nước đi hợp lệ nào. Tài liệu nêu hai trường hợp:

1. **Đối phương hết toàn bộ quân** vì bị ăn hết.
2. **Đối phương vẫn còn quân nhưng tất cả bị chặn**, không có nước đi hợp lệ.

**Yêu cầu tối thiểu:** Chỉ cần phát hiện chắc chắn **trường hợp 1**, thông báo người thắng và kết thúc chương trình. Phát hiện trường hợp 2 được đề xuất làm tính năng nâng cao.

---

## III. Hệ thống ký hiệu và đánh số ô (Checkers Notation)

*Dựa trên mục 1.3, trang nội dung 8–9.*

Thay vì nhập cặp hàng–cột, các ô **có thể đứng** được đánh số **1 đến 32**. Theo góc nhìn với quân Black ở phía dưới, sơ đồ số ô như sau (`·` là ô không dùng):

```text
Hàng 1:  ·   1   ·   2   ·   3   ·   4
Hàng 2:  5   ·   6   ·   7   ·   8   ·
Hàng 3:  ·   9   ·  10   ·  11   ·  12
Hàng 4: 13   ·  14   ·  15   ·  16   ·
Hàng 5:  ·  17   ·  18   ·  19   ·  20
Hàng 6: 21   ·  22   ·  23   ·  24   ·
Hàng 7:  ·  25   ·  26   ·  27   ·  28
Hàng 8: 29   ·  30   ·  31   ·  32   ·

           PHÍA NGƯỜI CHƠI BLACK
```

Ví dụ:

- `21-17`: đi thường từ ô 21 sang ô 17.
- `15x24`: nhảy từ ô 15 sang ô 24 và ăn một quân đối phương.
- `15x24 24x31 31x22 22x13`: ký hiệu một chuỗi ăn liên tiếp mà tài liệu đưa ra.

Dấu `-` biểu thị nước đi thường, dấu `x` hoặc `×` biểu thị nước ăn. **Người chơi không nhất thiết phải gõ các dấu này**: ở chương trình tối thiểu, họ nhập **hai số ô** theo các lời nhắc.

---

## IV. Yêu cầu chức năng bắt buộc của chương trình

*Dựa trên mục 2, trang nội dung 10–12.*

### 1. Hiển thị bàn cờ ở mỗi lượt (Game State Display)

Chương trình **phải** in được trạng thái bàn cờ lên terminal MARS sau mỗi lượt. Đề cung cấp một kiểu minh họa:

```text
 - r - r - r - r
r - r - r - r -
 - r - r - r - r
0 - 0 - 0 - 0 -
 - 0 - 0 - 0 - 0
b - b - b - b -
 - b - b - b - b
b - b - b - b -
```

| Ký hiệu | Ý nghĩa |
|---|---|
| `r` | Quân thường Red |
| `b` | Quân thường Black |
| `R` | Quân King Red |
| `B` | Quân King Black |
| `0` | Ô hợp lệ nhưng đang trống |
| Khoảng trắng / dấu `-` để trình bày | Ô không thể sử dụng |

Đề không yêu cầu phải trình bày giống hệt mọi dấu cách của ví dụ, nhưng bàn cờ phải **thể hiện đúng vị trí và loại quân**.

### 2. Nhập và thực hiện nước đi (Making a Move)

Ở lượt của một người chơi, chương trình thực hiện:

1. In bên đang chơi (`Black's turn.` hoặc `Red's turn.`).
2. Hỏi số ô xuất phát (`Enter starting square:`).
3. Hỏi số ô đích (`Enter landing square:`).
4. Kiểm tra tính hợp lệ.
5. Nếu sai, in thông báo lỗi và yêu cầu nhập lại.
6. Nếu đúng, cập nhật bàn cờ; nếu là nước ăn, tiếp tục xử lý khả năng ăn liên tiếp.
7. Sau khi lượt hoàn tất, kiểm tra thắng và chuyển sang đối phương nếu ván còn tiếp tục.

Ví dụ theo đề:

```text
Black's turn.
Enter starting square: 21
Enter landing square: 17
```

### 3. Kiểm tra hợp lệ (Move Validation)

Đề yêu cầu ít nhất phải kiểm tra:

- Ô xuất phát có quân cờ không?
- Quân ở ô xuất phát có thuộc người đang chơi không?
- Quân đó có được phép tới ô đích hay không, xét **hướng di chuyển** và **trạng thái ô đích**?

Để triển khai chắc chắn, còn nên kiểm tra tính hợp lệ của số ô nhập (1–32), bước đi chéo, quân bị nhảy qua khi ăn và các ràng buộc trong chuỗi ăn.

Ví dụ lỗi từ tài liệu:

```text
Black's turn.
Enter starting square: 21
Enter landing square: 13
Not a valid move! Try again.
Enter starting square:
```

**Khi nước đi không hợp lệ:** không được tự ý thay đổi bàn cờ hoặc chuyển lượt.

### 4. Nhập bước tiếp theo của chuỗi ăn

Khi một nước ăn tạo cơ hội ăn tiếp, chương trình phải thông báo và hỏi **ô đích tiếp theo**, ví dụ:

```text
Red's turn.
Enter starting square: 9
Enter landing square: 18
Captured Black's piece.

[Hiển thị bàn cờ cập nhật]

Chaining possible.
Enter landing square:
```

Quân xuất phát cho lần nhảy tiếp theo đã được xác định: đó là quân vừa đáp xuống ô đích trước đó.

---

## V. Các chức năng bổ sung để tăng điểm (Extra Tasks)

*Dựa trên mục 3, trang nội dung 13–14.*

**Điểm quan trọng:** Sản phẩm chỉ đáp ứng mục 1 và 2 được xem là bản tối thiểu, có mức điểm tối đa:

- **9/10** đối với chương trình thông thường.
- **8/10** đối với chương trình Honors.

Muốn đạt điểm cao hơn phải có tính năng bổ sung. Đề không quy định mỗi tính năng được bao nhiêu điểm; giảng viên xét **độ khó** và **chất lượng thực hiện**.

### 1. Nhóm cải thiện trải nghiệm (Quality of Life)

Đề gợi ý:

1. Hiển thị bàn cờ đẹp hơn, dễ quan sát hơn.
2. Xoay bàn cờ theo góc nhìn người đang chơi.
3. Điều chỉnh cách đánh số ô theo góc nhìn của người đang chơi (ví dụ người Red vẫn có ô 29 tại góc dưới bên trái của họ).
4. Thay hệ thống nhập liệu: chọn quân trước, chương trình liệt kê các nước đi hợp lệ để chọn; áp dụng tương tự cho chuỗi ăn.
5. Thông báo lỗi cụ thể hơn: giải thích vì sao nước đi sai.
6. Nhận diện điều kiện thắng khi đối thủ **còn quân nhưng bị chặn hết đường đi**.
7. Cho phép đề nghị hòa; kết thúc hòa nếu hai bên đều đồng ý.
8. Cho phép bắt đầu ván mới mà không phải thoát rồi chạy lại chương trình.
9. Tự đề xuất tính năng tiện ích khác, kèm lý do và giải thích cách cài đặt.

### 2. Nhóm luật nâng cao (Advanced Rulesets)

Đề gợi ý:

1. **Mandatory Capture:** Có thể ăn từ đầu lượt thì **bắt buộc** phải ăn.
2. Mở rộng bàn cờ lên **10×10** với **15 hoặc 20 quân ban đầu**.
3. Hỗ trợ biến thể luật khác, ví dụ **Flying King** (King đi xa trên đường chéo) hoặc quân thường có thể đi lùi từ đầu.
4. Tự đề xuất thay đổi khác có độ khó cao hơn.

> Nên hoàn thiện phiên bản tối thiểu trước khi thử các biến thể làm thay đổi thuật toán di chuyển.

---

## VI. Quy định làm bài, nộp bài và tiêu chí đánh giá

*Dựa trên mục 4, trang nội dung 15.*

### 1. Quy định chính

| Vấn đề | Quy định từ tài liệu |
|---|---|
| Quy mô nhóm | **Tối đa 3 thành viên** |
| Công nghệ | **MARS MIPS Assembly** |
| Sử dụng AI để hỗ trợ lập trình | **Không bị cấm**, nhưng phải ưu tiên tự hiểu và thiết kế |
| Sao chép mã nguồn nhóm khác | Không được phép; các bên liên quan có thể bị ảnh hưởng điểm |
| Báo cáo / mã nguồn / demo / vấn đáp | **Giảng viên sẽ thông báo riêng** |
| Hạn nộp | **Không được ghi trong PDF** |
| Cách nộp và định dạng tệp nộp | **Không được ghi cụ thể trong PDF** |

Tài liệu còn cho biết sẽ không có các câu hỏi “harmony” trong kỳ thi cuối kỳ liên quan đến bài làm này, do chỉ một số lớp thực hiện bài tập lớn này.

### 2. Các tiêu chí có thể được đánh giá

- Chương trình chạy đúng chức năng.
- Mã nguồn dễ đọc.
- Cấu trúc tổng thể hợp lý.
- Hiểu được nguyên lý hoạt động của MIPS Assembly.
- Kỹ năng viết báo cáo và/hoặc trình bày kết quả.

---

## VII. Gợi ý cách triển khai bằng MIPS (không phải đặc tả bắt buộc)

### 1. Chia chương trình thành các module

| Tên hàm/nhãn đề xuất | Vai trò |
|---|---|
| `init_board` | Khởi tạo dữ liệu bàn cờ và quân ban đầu |
| `print_board` | In trạng thái bàn cờ |
| `input_move` | Nhập ô xuất phát và ô đích |
| `validate_move` | Kiểm tra tính hợp lệ của nước đi |
| `execute_move` | Cập nhật vị trí quân và xóa quân bị ăn |
| `check_chain` | Kiểm tra nước ăn tiếp theo của cùng quân |
| `check_promotion` | Kiểm tra và thực hiện phong King |
| `check_winner` | Kiểm tra điều kiện thắng |
| `main` | Điều phối vòng lặp toàn bộ trò chơi |

Đây là **tên nhãn gợi ý**, không phải API bắt buộc. Nhóm có thể đặt tên khác và chia module khác.

### 2. Luồng chương trình

```text
Khởi tạo bàn cờ
       |
       v
Hiển thị trạng thái
       |
       v
Thông báo lượt và nhận nước đi
       |
       v
Kiểm tra hợp lệ ---- sai ----> Báo lỗi, nhập lại
       |
      đúng
       |
       v
Thực hiện nước đi / cập nhật bàn cờ
       |
       v
Nếu ăn quân: kiểm tra ăn tiếp
       |             |
       |          Có thể ăn tiếp
       |             |
       |       Nhập ô đích tiếp theo
       |             |
       |         Tiếp tục cùng quân
       |
       v
Kiểm tra phong King và chiến thắng
       |
       +---- Có người thắng ----> Thông báo, kết thúc
       |
       +---- Chưa thắng -------> Đổi lượt, lặp lại
```

**Lưu ý về thứ tự xử lý:** Nếu một Pawn đến hàng cuối trong khi đang ăn, phải cho quân được phong King ngay tại thời điểm đó, để kiểm tra đúng những hướng ăn mới của King trong chuỗi.

### 3. Gợi ý cách biểu diễn bàn cờ

Một phương án gọn là dùng mảng **32 phần tử**, mỗi phần tử ứng với một ô hợp lệ đã đánh số. Chẳng hạn quy ước:

- `0`: ô trống.
- `1`: Black Pawn.
- `2`: Black King.
- `-1`: Red Pawn.
- `-2`: Red King.

Đây là **phương án tự đề xuất**, không phải quy định của đề. Cũng có thể dùng 64 ô nếu việc in bàn cờ và tính tọa độ thuận tiện hơn.

---

## VIII. Checklist kiểm thử

### A. Yêu cầu cơ bản

- [ ] Khởi tạo bàn cờ 8×8 với 12 quân mỗi bên.
- [ ] Đặt quân vào đúng 32 ô sử dụng.
- [ ] Black đi trước.
- [ ] In chính xác bàn cờ mỗi lượt.
- [ ] Nhập được ô xuất phát và ô đích.
- [ ] Từ chối số ô nằm ngoài khoảng 1–32.
- [ ] Từ chối ô xuất phát trống.
- [ ] Từ chối chọn quân của đối phương.
- [ ] Từ chối ô đích đang có quân.
- [ ] Pawn chỉ di chuyển chéo tiến một ô khi đi thường.
- [ ] King đi chéo tiến/lùi một ô khi đi thường.
- [ ] Nhảy ăn quân đúng hướng và đúng khoảng cách.
- [ ] Xóa đúng quân đối phương khi bị ăn.
- [ ] Không chuyển lượt giữa một chuỗi ăn chưa kết thúc.
- [ ] Chỉ yêu cầu ô đích tiếp theo khi đang ăn liên tiếp.
- [ ] Phong Pawn thành King ở hàng cuối.
- [ ] Cho King vừa phong tiếp tục ăn ngược hướng nếu có thể.
- [ ] Thông báo người thắng và kết thúc khi đối phương hết quân.
- [ ] Không thay đổi bàn cờ hoặc lượt nếu nhập nước đi sai.

### B. Các tính năng tăng điểm có thể lựa chọn

- [ ] Giao diện terminal rõ đẹp hơn.
- [ ] Hiển thị danh sách nước đi hợp lệ.
- [ ] Thông báo nguyên nhân nước đi sai.
- [ ] Phát hiện đối thủ không còn nước đi hợp lệ.
- [ ] Bắt buộc ăn ngay từ đầu lượt nếu có thể.
- [ ] Chơi ván mới mà không khởi động lại.
- [ ] Cơ chế đề nghị hòa.
- [ ] Xoay bàn cờ theo bên chơi.
- [ ] Luật nâng cao khác (nếu đủ thời gian và có kiểm thử).

---

## IX. Kết luận

Bài tập yêu cầu xây dựng **trò cờ đam hai người chơi chạy trên MARS bằng MIPS Assembly**. Hạt nhân kỹ thuật là quản lý bàn cờ, kiểm tra nước đi, ăn quân, bắt buộc ăn liên tiếp, phong cấp King và xác định thắng tối thiểu khi đối thủ hết quân. Những yêu cầu này cần hoạt động ổn định trước khi mở rộng trò chơi để tăng điểm.

**Thứ tự triển khai nên ưu tiên:** (1) khởi tạo + in bàn cờ; (2) nhập và kiểm tra nước đi thường; (3) ăn quân và chuỗi ăn; (4) phong King; (5) điều kiện thắng và kiểm thử; (6) các tính năng bổ sung.

---

**Tài liệu tham chiếu:** *Checkers boardgame with MARS MIPS Assembly*, Computer Architecture Lab (CO2008), Faculty of Computer Science and Engineering, Ho Chi Minh City University of Technology, đề ghi tháng 4/2025. Nội dung dịch/diễn giải từ PDF được cung cấp; các đề xuất kỹ thuật được gắn nhãn rõ ràng để không nhầm với yêu cầu chính thức.
