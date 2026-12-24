# ControllCenter Plus 1.2.6-122 · Rootless

Cài đè gói DEB lên bản 121 rồi Respring. Gói dành cho iOS 15 trở lên, jailbreak rootless, hỗ trợ arm64 và arm64e. Cần MobileSubstrate, CCSupport và PreferenceLoader.

## Đồng bộ viền sáng khi vuốt hai chiều

- Khi vuốt mở, vuốt đóng hoặc đổi hướng, viền theo lớp đang hiển thị của từng mô-đun. Lớp cha tiếp tục điều khiển chuyển động và độ mờ của cả ô. Mã theo dõi riêng biểu tượng, GIF hoặc nội dung nằm bên trong ô.
- Khi hệ thống xác nhận đóng trước lúc các nút biến mất, các viền đang sáng được phép mờ tiếp trong tối đa 350 ms. Viền đã tắt không bật trở lại trong giai đoạn này. Khi có tín hiệu đóng hẳn hoặc bảng bị gỡ, bộ theo dõi dừng ngay.
- Các giá trị tiến độ lặp lại không kéo dài việc lấy mẫu. Khi mở, nếu giao diện còn thiếu nội dung thì thời gian theo dõi có thể kéo dài từ 350 đến 650 ms tính từ lần thay đổi gần nhất. Đây là giới hạn theo dõi, viền không phải chờ hết khoảng này mới xuất hiện.
- Giữ nguyên kiểu viền, màu, độ nét, tốc độ hiệu ứng, nhịp thích ứng tới 120 Hz cùng các giới hạn khi thiết bị nóng. Không thay đổi tùy chọn, chủ đề, video, âm thanh hay MusicPlus.

## Kiểm thử trên Linux

Xem hướng dẫn công cụ trong phần lịch sử. Các bài Objective-C cần Clang và libobjc-14-dev. Đặt đường dẫn phù hợp với máy đang dùng.

```sh
bash Tools/linux-build.sh --rootless-only
deb=packages/com.saoqiang.controllcenter_1.2.6-122_iphoneos-arm64.deb
bash Tests/run.sh "$deb"
python3 -B Tests/opening121.py /path/to/src120 /path/to/src121
python3 -B Tests/connection120.py /path/to/src119
python3 -B Tests/upgrade122.py /path/to/121.deb "$deb"
```

Dùng `python3 -B Tests/opening121.py` để chỉ chạy bản hiện tại. Bài thử dùng các hàm thực trong mã nguồn với lớp hiển thị và nhịp màn hình mô phỏng. Tệp `Tests/swipe122.m` bổ sung các tình huống đóng, đổi hướng, tín hiệu trùng và hủy. Bài cài đè dùng dữ liệu mẫu trong thư mục tạm.

Chưa chạy trên iPhone. Để đối chiếu trên máy, hãy thử vuốt nhanh, kéo chậm, dừng, đổi hướng rồi hủy, nhất là với đèn pin, QR, thanh trượt và Connectivity khi tách hoặc gộp. Thử cả GIF và nhấn giữ mở rộng. Quan sát khung đầu và cuối của từng nút và xem còn viền sau khi đóng hay không. Mức tiêu thụ pin, nhiệt và nhịp hiển thị thực tế cần đo trên thiết bị.

---

# ControllCenter Plus 1.2.6-121 · Rootless

Bản 121 sửa độ trễ của viền sáng khi kéo mở Trung tâm điều khiển. Bạn có thể cài đè lên bản 120 rồi Respring. Giữ nguyên các tùy chọn hiện có. Gói yêu cầu iOS 15 trở lên, jailbreak rootless, MobileSubstrate, CCSupport và PreferenceLoader. Gói chứa arm64 và arm64e.

## Viền sáng khi kéo xuống

Khi iOS bỏ qua các giá trị tiến độ trung gian, bản cũ có thể giữ viền ở mức ẩn cho đến khi hệ thống xác nhận đã mở xong. Bản 121 dùng lớp hiển thị thực của từng mô-đun để quyết định khi nào có thể theo nội dung của nút. Độ mờ và chuyển động của lớp cha vẫn do Core Animation điều khiển. Biểu tượng, GIF và các ô đã tách giữ nguyên cách vẽ. Khi hủy thao tác hoặc đổi hướng, phần theo dõi khi mở nhường lại cho các điều kiện đóng và ẩn hiện có.

Bản này tận dụng bộ lấy mẫu ngắn hiện có, giữ nguyên chế độ nhịp hình thích ứng kể cả trên màn hình hỗ trợ 120 Hz. Không thêm bộ hẹn giờ bật viền hoặc vòng lặp chạy thường trực. Không thay đổi cài đặt, chủ đề, màn hình mở rộng, nền, âm thanh hoặc MusicPlus.

## Kiểm tra

Trên Linux, dùng công cụ ở phần lịch sử bên dưới. Các bài Objective-C cần Clang và libobjc-14-dev. Thay đường dẫn mẫu bằng đường dẫn thực tế.

```sh
bash Tools/linux-build.sh --rootless-only
python3 -B Tests/opening121.py /path/to/src120
python3 -B Tests/upgrade121.py /path/to/120.deb packages/com.saoqiang.controllcenter_1.2.6-121_iphoneos-arm64.deb
```

Có thể chạy `python3 -B Tests/opening121.py` riêng để chỉ kiểm tra nguồn hiện tại. Bài thử dùng chính các hàm tính độ hiện và xử lý tín hiệu mở, với lớp hiển thị mô phỏng. Trường hợp vuốt nhanh bỏ qua tiến độ trung gian được so với độ hiện của nội dung nút ở 60, 90 và 120 Hz. Kiểm tra cài đè dùng giải nén vào thư mục tạm chứa dữ liệu mẫu.

Chưa kiểm chứng trên iPhone. Để đối chiếu trên thiết bị, giữ nguyên chủ đề và kiểu viền, thử vuốt nhanh, kéo chậm, dừng giữa chừng, hủy rồi mở lại. So sánh khung đầu tiên thấy biểu tượng và viền ở nút đèn pin, QR, các thanh điều chỉnh và Connectivity. Thử cả khi tách và gộp các ô, bật GIF và nhấn giữ mở rộng. Kiểm tra khi đóng để chắc chắn màn hình chính không còn viền.

---

## Lịch sử bản 120

Bản 120 sửa hai lỗi hiển thị khi bật **Tách mô-đun** cho Connectivity. Giữ nguyên mã gói `com.saoqiang.controllcenter`, thiết lập, chủ đề, dữ liệu và các phụ thuộc của bản 119. Yêu cầu iOS 15 trở lên, jailbreak rootless, MobileSubstrate, CCSupport và PreferenceLoader. Gói chứa arm64 và arm64e.

- **Viền sáng.** Khi chủ đề dùng biểu tượng gốc ở lớp bên cạnh, viền của ô tách đi theo tiến độ mở bảng. Biểu tượng dự phòng đã ẩn không còn giữ viền ở độ mờ bằng 0. Viền có GIF vẫn theo GIF và các ô dùng biểu tượng mặc định vẫn theo biểu tượng đó.
- **Ẩn Nền Trung Tâm Điều Khiển.** Khi bật tùy chọn này, cả nền của bảng tạm và nền của các ô xung quanh đều trong suốt khi nhấn giữ, mở rộng và thu về. Khi tắt, giữ nguyên màu và độ mờ cũ, kể cả với Giảm độ trong suốt.

## Cập nhật từ 119

Cài đè DEB rootless qua trình quản lý gói, rồi Respring. Không cần đặt lại tùy chọn. Giữ gói 119 nếu muốn quay lại.

## Kiểm tra bản 120

Trên Linux, dùng công cụ và các phụ thuộc ở phần lịch sử bên dưới. Thay đường dẫn mẫu bằng thư mục nguồn đã giải nén và tệp DEB tương ứng của 119.

```sh
bash Tools/linux-build.sh --rootless-only
python3 -B Tests/upgrade120.py /path/to/119.deb packages/com.saoqiang.controllcenter_1.2.6-120_iphoneos-arm64.deb
# Các bài sau dùng Clang và libobjc-14-dev
python3 -B Tests/connection120.py /path/to/src119
bash Tests/objc119.sh
bash Tests/fade49.sh
```

Bài `connection120.py` chạy hai hàm xử lý trên lớp mô phỏng. Có thể bỏ tham số đường dẫn để chỉ thử bản 120. Bài `upgrade120.py` so sánh nội dung gói và giải nén chồng với dữ liệu mẫu. Các bài trên Linux chưa kiểm chứng hình ảnh, cảm ứng hoặc tốc độ khung trên iPhone.

Trên iPhone, bật viền sáng và tách các ô kết nối. Vuốt mở nhanh rồi chậm, kéo ngược giữa chừng và mở lại. Kiểm tra viền sáu ô xuất hiện cùng các mô-đun khác với chủ đề đang dùng. Bật ẩn nền, nhấn giữ Wi-Fi rồi Bluetooth, thu về và kiểm tra cả hai chiều. Tắt ẩn nền để đối chiếu màu cũ. Kiểm tra thêm một ô dùng GIF và một ô mặc định.

---

## Lịch sử bản 119

Bản 119 dành cho thiết bị jailbreak rootless có MobileSubstrate, CCSupport và PreferenceLoader. Gói đặt yêu cầu iOS từ 15.0, chứa arm64 và arm64e. Mã gói vẫn là `com.saoqiang.controllcenter`. Không đổi tên tệp dữ liệu, khóa thiết lập, thư viện ảnh, chủ đề, video hay các lựa chọn hiệu ứng của bản 118.

## Cài đè và kiểm tra

Sao lưu thiết lập quan trọng. Mở tệp DEB rootless bằng trình quản lý gói, xem các phụ thuộc, cài đè bản 118 rồi khởi động lại giao diện (Respring). Chỉ dùng gói này cho môi trường rootless thông thường. Không cần xóa tệp cá nhân trước khi cập nhật.

- **Kết nối.** Dùng kích thước khung phát thực cho lớp chuyển động, giữ các vùng cắt của video chung và đồng bộ độ mờ ảnh tĩnh. Ô video riêng có thể dùng lại khung cuối khi hạ xuống, với giới hạn 2 MiB mỗi khung và thời hạn 15 giây tính từ lần chuyển giao cuối. Khi hết hạn, khi thiếu bộ nhớ hoặc không có khung phù hợp, dùng ảnh đại diện.
- **Phát video.** Tách thời hạn hiển thị khỏi thời điểm giải mã khi cần chọn bớt khung của nguồn nhịp đều. Giữ nguyên chính sách chọn hình và thời lượng. Không nội suy khung. Ưu tiên bỏ công việc nằm ngoài vùng cuộn và tránh chạy hai nền MusicPlus khi có thể xác định lớp trên che kín lớp dưới.
- **Vòng lặp ngắn.** Với bản video cắt riêng đủ điều kiện (tối đa 2 giây, 40 khung, 20 fps, diện tích tương đương 512 × 256 pixel), giữ bản sao NV12 độc lập của một vòng hoàn chỉnh. Không mã hóa lại. Giới hạn dự trù 6 hoặc 12 MiB tùy RAM, thu hồi khi có cảnh báo bộ nhớ hoặc dừng luồng. Nếu không đủ chỗ hoặc thông tin ảnh không bảo toàn được, trình đọc hoạt động như trước. Video dài vẫn cần giải mã các khung phụ thuộc trước khi lọc đầu ra.
- **GIF và giao diện.** Giảm lượt quét lặp với nút đã gắn đúng, tránh làm việc khi tắt và không cần dọn dữ liệu cũ. Khi đóng và mở lại nhanh có thể dùng lại tối đa 4 tấm khung trong 900 ms, giới hạn 4 hoặc 8 MiB. Không dùng lại bản thu nhỏ nếu ngân sách mới thay đổi. Giữ giới hạn dữ liệu và độ phân giải nhập hiện có. GIF rất dài vẫn có thể bị giới hạn độ nét.
- **MusicPlus và âm thanh.** Tái sử dụng phép tính hình học, gộp lệnh đường vẽ và thử đăng ký lại thông báo khi dịch vụ phục hồi. Giữ số điểm, màu, hạt, nét vẽ và các kiểu hiệu ứng.
- **Chủ đề, viền và cụm nút.** Kiểm tra nhanh dấu thay đổi của tệp và thư mục, giữ đường dự phòng quét đầy đủ. Tái sử dụng dữ liệu PNG, CAML và tọa độ quỹ đạo, tránh cập nhật lớp ghép khi không đổi. Khi bật Giảm chuyển động trong iOS, viền đứng yên và tiếp tục khi tắt tùy chọn này nếu nhiệt độ cho phép.

## Kiểm thử bản 119

Trên Debian 13 x86_64, cài các phụ thuộc hệ thống như phần bản 117 rồi chạy từ thư mục gốc. Công cụ Linux kiểm tra SHA-256 trước khi dùng SDK và trình biên dịch.

```sh
bash Tools/linux-build.sh --rootless-only
python3 -B Tests/upgrade119.py /path/to/118.deb packages/com.saoqiang.controllcenter_1.2.6-119_iphoneos-arm64.deb
# Tuỳ chọn với Clang và libobjc-14-dev cho máy Linux
bash Tests/objc119.sh
```

Bộ chính `Tests/run.sh` chạy cả các bài cadence119, flight119, loop119, music119, gif119 và theme119. Kiểm tra cài đè dùng giải nén chồng và dữ liệu mẫu. Các bài Linux không mô phỏng toàn bộ UIKit, dịch vụ âm thanh hay GPU. Chưa kiểm tra trực tiếp trên iPhone. Nhịp 120 Hz cần màn hình hỗ trợ và phụ thuộc iOS, nhiệt độ, nguồn điện, chế độ quay và loại hiệu ứng. Video vẫn có nhịp riêng theo nguồn.

Trên máy thật, thử vuốt chậm, hủy giữa chừng, nhấn giữ ô ngang có video dọc đánh số khung, xoay máy, đổi chủ đề khi bảng đang hiện, khóa và mở lại. So độ sáng, độ nét, mức âm lượng và trạng thái Wi-Fi, Bluetooth với bản 118. Đo thời gian khung và năng lượng cùng thiết lập khi bật riêng video, GIF, MusicPlus, sau đó khi bật đồng thời. Thử cả khi không quay màn hình. Kiểm tra việc dừng khi đóng bảng và tiếp tục khi đổi đầu ra âm thanh.

---

## Lịch sử bản 118


## Video khi tách mô đun Connectivity

Bản 118 dành cho iOS 15.0 trở lên trong môi trường jailbreak Rootless, với MobileSubstrate, CCSupport và PreferenceLoader. Gói chứa cả arm64 và arm64e. Có thể cài đè bản 117 rồi khởi động lại giao diện (Respring). Giữ nguyên thiết lập, ảnh và video đã chọn.

- Nếu dùng một video chung, mỗi nút hiển thị phần tương ứng của cùng một hình. Khoảng trống giữa các nút để lộ nền phía sau. Nhấn giữ một nút để mở rộng từ đúng vùng ảnh đó.
- Khi dùng video riêng, nút được nhấn giữ hình của nó trong lúc chuyển sang nền chung đã chọn. Các nút còn lại thu theo biểu tượng. Nếu không đặt nền chung, bảng mở rộng trở về nền mặc định.
- Lớp chuyển cảnh nhận khung hình từ luồng có sẵn hoặc dùng ảnh đại diện trong khi chờ. Khi thu gọn, các nút thật nhận lại nền. Bản này giữ cách hiển thị màu biểu tượng của bản 117.

## Biên dịch và kiểm tra bản 118

Từ thư mục gốc trên Debian 13 x86_64, dùng các phụ thuộc được liệt kê ở phần bản 117.

```sh
bash Tools/linux-build.sh --rootless-only
bash Tests/run.sh
python3 -B Tests/upgrade118.py /path/to/117.deb packages/com.saoqiang.controllcenter_1.2.6-118_iphoneos-arm64.deb
# Tùy chọn, cần Clang và libobjc-14-dev
bash Tests/objc117.sh
```

Bộ kiểm tra trên Linux mô phỏng chuyển động và việc chuyển khung hình giữa các lớp hiển thị. Để kiểm tra trên iPhone, bật tách mô đun và đặt Wi‑Fi cạnh Dữ liệu di động. Thử nhấn giữ lần lượt từng ô rồi thu gọn ba lần. Quan sát khoảng trống giữa hai ô, vị trí chi tiết trong video, màu biểu tượng và lúc các nút xuất hiện lại. Thử thêm thao tác đổi chiều nhanh, ảnh tĩnh, video riêng từng ô và trường hợp tắt nền video. Chưa có kết quả thử nghiệm trực tiếp trên iPhone cho bản này.

## Lịch sử bản 117


## Ảnh, video nền và màu của Connectivity

Bản 117 giữ nguyên mã gói, thư viện, cài đặt và các tệp người dùng của bản 116. Yêu cầu iOS 15.0 trở lên, môi trường jailbreak Rootless, MobileSubstrate, CCSupport và PreferenceLoader. Gói có hai kiến trúc arm64 và arm64e.

- Lúc mở, ảnh hoặc khung hình đầu tiên có thể hiện ngay khi đã sẵn sàng. Chỉ một lớp điều chỉnh độ mờ của nền. Mẫu tiến độ bằng 0 khi đang mở, thay đổi bố cục và trạng thái của hiệu ứng viền không còn tự ẩn nền.
- Lúc đóng, hệ thống hoặc cử chỉ vuốt lên bắt đầu theo dõi. Mã kết hợp tiến độ và độ hiển thị của các hàng nút. Khi xác nhận đóng mà các hàng không báo độ mờ, hiệu ứng dự phòng kéo dài tối đa 210 ms trên đồng hồ mô phỏng. Đây không phải số đo độ trễ trên iPhone. Hủy chuyển cảnh sẽ khôi phục nền.
- Video của ô Connectivity tiếp tục chạy phía sau các nút. Bỏ lớp trắng bổ sung 34% ở dạng thu gọn và 22% ở dạng mở rộng. Giữ nguyên màu trạng thái, mặt nạ và biểu tượng gốc. Các ô khác vẫn dùng hiệu ứng cũ.

## Biên dịch và kiểm tra bản 117

Dùng Debian 13 x86_64 với Bash, curl, tar, xz, dpkg-deb, GCC, Python 3, FFmpeg có libx264 và ffprobe. Chạy từ thư mục gốc của mã nguồn.

```sh
bash Tools/linux-build.sh --rootless-only
bash Tests/run.sh
python3 -B Tests/upgrade117.py /path/to/116.deb packages/com.saoqiang.controllcenter_1.2.6-117_iphoneos-arm64.deb
# Tùy chọn, cần Clang và libobjc-14-dev trên Debian
bash Tests/objc117.sh
```

Bộ kiểm thử dùng mô hình C và các đối tượng thay thế UIKit trên Linux. Trên iPhone, thử mở nhanh ba lần từ Màn hình chính và Cài đặt, sau đó thử vuốt chậm, giữ giữa chừng rồi kéo ngược. So sánh khi dùng ảnh tĩnh, video riêng và video cùng lúc ở nền và Connectivity. Kiểm tra cả dạng mở rộng, đặc biệt màu của Wi‑Fi, Bluetooth và dữ liệu di động. Thử thêm khi bật Giảm chuyển động và ghi màn hình. Không cần chọn lại ảnh hay video khi cài đè.

## Lịch sử bản 116

## Trở về màn hình chính khi dùng ảnh và video nền

Bản 116 giữ mã gói `com.saoqiang.controllcenter`, cấu trúc thư viện, dữ liệu và các khóa cài đặt của bản 115. Cài đặt Rootless từ iOS 15.0 cần MobileSubstrate, CCSupport và PreferenceLoader. Gói chứa arm64 và arm64e.

Trên một số đường chuyển cảnh, iOS có thể báo tiến độ đóng trong khi các ô vẫn hiển thị đủ và chưa gọi `viewWillDisappear`. Ở bản 115, nếu không nhận được tiến độ qua setter cũ hoặc cử chỉ cạnh dưới, nền có thể đứng yên trong đoạn này. Đây là tình huống mô phỏng được bằng thuật toán. Độ trễ thực tế của SpringBoard cần đo trên thiết bị.

- Ảnh và video dùng thêm tiến độ đóng của lớp phủ hệ thống. Nếu iOS xác nhận đóng mà thiếu các mẫu kéo, nền chuyển mờ trong tối đa 65 ms theo đồng hồ hiệu ứng, không chờ kết thúc việc gỡ bộ điều khiển. Con số này không phải thời gian phản hồi đo trên thiết bị. Khi thiếu tín hiệu này, mã vẫn theo dõi cử chỉ đóng sẵn có ở lưới, phần đầu bảng và cạnh dưới. Không tạo bộ nhận cử chỉ mới.
- Khi đảo hướng, nền có thể hiện trở lại. Khi đóng hẳn, mã bỏ qua thông báo biến mất trùng, dừng nguồn trước khi gỡ lớp và tránh gọi xóa khung hình đồng bộ trên lớp đã bỏ.
- Tránh duyệt lại cả lưới khi chỉ có nền và bố cục vẫn phù hợp. Đưa thông tin chẩn đoán của bảng và ô sang hàng đợi riêng theo thứ tự. Giữ nguyên kênh đồng bộ âm lượng.
- Không thay đổi độ phân giải ảnh, tốc độ phát tệp, bố cục, MusicPlus hay tùy chọn của người dùng.

## Biên dịch và xác minh bản 116

Chạy trên Debian 13 x86_64 có Bash, curl, tar, xz, dpkg-deb, GCC, Python 3, FFmpeg có libx264 và ffprobe. Công cụ tải và xác minh mã băm của SDK cùng bộ biên dịch. Bản dựng chỉ dành cho Rootless dùng lệnh sau.

```sh
bash Tools/linux-build.sh --rootless-only
```

Nếu đã có gói, chạy từ gốc SRC. Kiểm thử nâng cấp cần cả DEB 115 và 116.

```sh
bash Tests/run.sh /path/to/116.deb
python3 -B Tests/upgrade116.py /path/to/115.deb /path/to/116.deb
```

`Tests/release116.c` kiểm tra tiến độ khi callback đến muộn, hủy cử chỉ và đóng mở liên tiếp ở 30, 60, 90 và 120 Hz. `Tests/exit116.py` kiểm tra liên kết mã. Đây là kiểm thử trên máy tính.

Trên iPhone, thử lần lượt ảnh tĩnh, video và nền cùng nhiều video ô. Ở mỗi chế độ, thử đóng ngay sau khi kéo xuống, đóng chậm, vuốt nhanh, giữ nửa chừng rồi đảo hướng, mở lại ngay và mở rộng một mô-đun. Lặp lại với ghi màn hình, Giảm chuyển động và chế độ nguồn điện thấp. Kiểm tra nền không che màn hình chính, video tiếp tục khi hủy đóng, không có khung nền lóe lại và các nút vẫn nhận thao tác.

## Lịch sử bản 115

Bản 115 giữ mã gói `com.saoqiang.controllcenter`, định dạng thư viện và các khóa cài đặt của bản 114. Gói cài vào `/var/jb/Library`, khai báo firmware từ iOS 15.0, MobileSubstrate, CCSupport và PreferenceLoader. Hai kiến trúc bên trong là arm64 và arm64e.

## Sửa biểu tượng 1×1 trong bản 115

Khi cùng bật **Âm Lượng Độ Sáng 1x1** và **Ẩn Nền Trung Tâm Điều Khiển**, hai ô độc lập dùng lớp biểu tượng phía trước. Biểu tượng hệ thống dùng hình loa hoặc mặt trời theo mức hiện tại, màu trắng có bóng để dễ nhìn trên nền sáng và tối. Kiểu biểu tượng có thể khác biểu tượng gốc theo thiết bị âm thanh. GIF và biểu tượng chủ đề được ưu tiên. Tắt ẩn nền để dùng lại cách hiển thị cũ.

Trên máy thật, thử đặt độ sáng 30%, âm lượng 98% cùng phần trăm và chú thích. Bật và tắt ẩn nền, vuốt từ 0 đến 100%, thử nút âm lượng vật lý và nhấn giữ mở rộng. Kiểm tra lại sau khi tắt cả hai dòng chữ hoặc bật GIF. Chạy thêm `bash Tests/square53.sh` trên Linux có Clang và GNU libobjc để thử luồng chọn biểu tượng với đối tượng mô phỏng.

## Điểm mới của bản 114

- Thư viện khóa lựa chọn trong lúc cập nhật. Tác vụ đọc danh sách, khôi phục giao dịch và xóa hoặc đổi tên chạy lần lượt. Khi lưu lựa chọn, mã kiểm tra lại thông tin và ảnh đại diện của tệp.
- Trong màn hình chọn video mô-đun, nhấn ⓘ để xem lý do giữ ảnh tĩnh, trạng thái bản nhẹ hoặc thử lại nếu có lỗi. Giới hạn chung là 15 nguồn riêng, tối đa 4 nguồn lớn. Các ô dùng chung một video có thể chia sẻ bộ giải mã.
- Video chỉ gán cho nút Connectivity đang ẩn được bỏ qua khi chuẩn bị và phát. Nút hiện dùng cùng tệp vẫn được xử lý. Ẩn nút cuối sẽ có cảnh báo hàng trống. Trong khung xem trước, có thể hiện lại cả sáu nút cỡ 1×1 và giữ nguyên thứ tự, màu sắc, lựa chọn video.
- GIF mới nhập giữ thời gian 10 ms. Nút nhạc và ảnh góc dùng mốc kết thúc cho vòng lặp rời rạc. Với GIF MusicPlus cũ từng bị kéo dài lúc nhập, hãy nhập lại từ GIF gốc nếu muốn khôi phục thời lượng. Các tệp cũ không bị ghi đè.
- Bộ nạp GIF tính lượng dữ liệu còn trống cho từng nhóm yêu cầu hiển thị. Khi cần, nó dùng bản nhỏ hoặc thu từng khung trên hàng đợi nền. Các ngưỡng 72 và 112 MiB là mục tiêu phân bổ mềm. Khi bộ nhớ ở mức nguy cấp, GIF mô-đun có thể tạm dừng và tự chạy lại khi điều kiện cho phép.
- Trang GIF và Video có mục **Quản lý liên kết mô-đun** khi đã lưu liên kết bổ sung. Khi hết chỗ, các mô-đun còn lại có thể chọn một vị trí thay thế. Chỉ vị trí được xác nhận mới bị gỡ lựa chọn và thông số riêng. Thư viện chung được giữ nguyên.
- Cải thiện kết quả tìm kiếm Video, bản dịch tiếng Trung và trạng thái lỗi tạo bản nhẹ. Vẫn giữ tên bộ nhớ đệm v113 để dùng lại bản nhẹ sau khi nâng cấp.

## Màn hình ProMotion và ghi màn hình

Ưu tiên tối đa 120 Hz trên màn hình hỗ trợ cho chuyển động nền khi tương tác, viền sáng trong lúc kéo, đường nối, ảnh album và các hoạt ảnh phù hợp. Trong khi ghi hình, iOS có thể hạ nhịp linh hoạt. Tiết kiệm pin, nhiệt độ cao, Giảm chuyển động và áp lực bộ nhớ vẫn được tôn trọng. Nhịp của video và GIF phụ thuộc nguồn, số ô đang phát và tải hệ thống. Bộ lọc video giữ thời gian liên tục giữa các vòng lặp, kể cả clip rất ngắn.

## Biên dịch và kiểm tra

Trên Linux x86_64 Debian 13, chạy từ thư mục gốc của SRC với Bash, curl, tar, xz, dpkg-deb, GCC, Python 3 và FFmpeg có libx264 cùng ffprobe. Công cụ tự tải và kiểm tra mã băm của Clang 22, iPhoneOS16.5.sdk, ld64 và ldid. Biên dịch Rootless và chạy bộ kiểm thử bằng lệnh sau.

```sh
bash Tools/linux-build.sh --rootless-only
```

Kết quả nằm ở `packages/com.saoqiang.controllcenter_1.2.6-115_iphoneos-arm64.deb`. Nếu đã có DEB, có thể chạy các lệnh sau để kiểm tra độc lập. Phép thử nâng cấp cần thêm DEB 114 ở đường dẫn tương ứng.

```sh
bash Tests/run.sh --host-only
bash Tests/run.sh packages/com.saoqiang.controllcenter_1.2.6-115_iphoneos-arm64.deb
python3 -B Tests/upgrade115.py /path/to/114.deb packages/com.saoqiang.controllcenter_1.2.6-115_iphoneos-arm64.deb
```

Bộ chính đã gồm release114, integration114, language84, video92, split113 và replay31. Khi thiếu FFmpeg hoặc ffprobe, chế độ host-only ghi rõ các bài bỏ qua. Chế độ kiểm tra gói yêu cầu đủ công cụ. Thử nghiệm trên Linux chỉ đánh giá mã, thuật toán, video mẫu và gói cài đặt. Cần xác nhận trên iPhone khi kéo đảo chiều, ghi màn hình, đổi nguồn âm thanh và chạy đồng thời video, GIF và MusicPlus.

## Lịch sử bản 113

Bản 113 được xây dựng từ mã nguồn 112. Phần Video Connectivity vẫn dùng sáu lựa chọn cũ và giữ các tệp gốc trong thư viện.

## Sử dụng

1. Bật công tắc tổng của tweak. Trong **Điều Chỉnh Bố Cục Connectivity**, bật **Tách mô-đun** và **Video Connectivity**.
2. Chọn một video cho mỗi nút. Nếu đã chọn ở bản 112, chỉ cần mở lại trang này. Để cả sáu nút hiện trên bảng, chọn kích thước 1×1 hoặc 2×1 cho từng nút.
3. Trong lần đầu hoặc sau khi đổi kích thước, để Cài đặt ở phía trước cho tới khi biểu tượng xử lý ở góc trên bên phải biến mất. Tắt chế độ nguồn điện thấp và dừng ghi màn hình trong lúc tạo bản nhẹ. Máy cần đủ dung lượng trống và nhiệt độ bình thường.
4. Mở Trung tâm điều khiển. Nếu một ô chỉ hiện ảnh, mở lại mục chọn video của ô đó và chạm ⓘ để xem trạng thái lần phát gần nhất.

## Thay đổi

- Cài đặt tạo bản sao video im lặng riêng cho nút vuông hoặc rộng, lấy phần giữa khung hình. Kích thước tối đa lần lượt là 256×256 và 512×256, tối đa 20 khung hình/giây. Video dùng chung giữa nhiều loại ô vẫn dùng chung luồng phát để giữ đúng khung hình.
- SpringBoard chuẩn bị trước ảnh đầu và thông tin video. Khi các nút hiện ra, các luồng nhẹ được khởi động lần lượt ngay trong lúc mở bảng. Khi đóng, các nút đang hiện tiếp tục nhận khung hình. Đổi hướng dùng lại luồng đang có. Khi bảng đã ẩn, việc đọc khung hình dừng lại.
- Khi đã có bản nhẹ, sáu nút được ưu tiên sau nhóm điều khiển chính và mô-đun đang mở rộng. Giữ giới hạn 15 nguồn riêng cùng lúc và tối đa bốn nguồn lớn. Nếu chưa có bản nhẹ và vượt giới hạn, một số nút sẽ hiện ảnh đầu.
- Khi có nhiều nguồn hoặc máy chịu tải, tốc độ gửi hình có thể giảm. Cảnh báo bộ nhớ, nhiệt độ cao, Giảm chuyển động hoặc iOS từ chối giải mã có thể khiến video tạm dừng.

## Kiểm tra

DEB 113 ghi SDK iOS 16.5. Công cụ biên dịch dùng Clang 22. Kiểm tra gói với `python3 Tests/verify_package.py <DEB>` và `python3 Tests/verify_overlay.py <DEB>`. Bộ kiểm tra mô phỏng dùng `bash Tests/run.sh --host-only`. Chạy thêm `python3 Tests/split113.py`, `python3 Tests/replay31.py` và `python3 Tests/video92.py` để kiểm tra dữ liệu video và bộ nhớ.

Chưa kiểm tra trên iPhone thật. Thử kéo chậm, đóng nửa chừng rồi mở lại, đóng hẳn và mở nhanh. Kiểm tra riêng Wi-Fi, Bluetooth sau khi đổi vị trí, chế độ ghi màn hình, viền sáng và GIF. Kết quả trên máy tính không đo độ trễ hiển thị thực tế của iOS.

## Bản 112

Bản 112 dùng mã nguồn 111 và giữ các khoá lưu nền cũ. Những công tắc mới mặc định tắt.

## Video Trung Tâm Điều Khiển

Bật công tắc tổng của tweak, sau đó bật công tắc tổng trong Video Trung Tâm Điều Khiển. Tìm tên mô-đun rồi bật mục đó để hiện Tuỳ Chỉnh Video. Có 51 mục cố định tính cả nền toàn bảng. Danh sách này bao phủ 33 tên bundle trong thư mục ControlCenter/Bundles của SDK iOS 16.4. Phần Cài đặt còn có thể nhận thêm tối đa bảy mã mô-đun Apple chưa có trong danh sách. Một số mô-đun chỉ có trên một số máy hoặc phiên bản iOS. Nền riêng của Music Plus có thể che lớp nền chung của ô.

CCVPN xuất hiện trong cả Video và GIF. Máy cần có sẵn nút CCVPN trong Trung tâm điều khiển. Trình nhận diện dùng thành phần cuối của mã mô-đun hoặc tên bundle CCVPN, CCVPNModule hay CCVPNControlCenterModule. Tweak không cài dịch vụ VPN. GIF CCVPN dùng một vị trí trống trong 13 vị trí bổ sung của bản 111. Nếu đã dùng hết, các lựa chọn cũ được ưu tiên.

## Video Connectivity

Trong Điều Chỉnh Bố Cục Connectivity, bật Tách mô-đun, sau đó bật Video Connectivity. Mỗi hàng có một biểu tượng, tên nút và trạng thái chọn nền. Chạm để chọn video. Vuốt sang trái và chọn Bỏ nền để gỡ khỏi nút, vẫn giữ tệp trong thư viện. Video từng nút chỉ cần công tắc tổng của tweak và hai công tắc trên.

- Có sáu lựa chọn cho Chế độ máy bay, Dữ liệu di động, Bluetooth, Wi-Fi, AirDrop và Điểm truy cập cá nhân. Đổi vị trí hoặc kích thước vẫn giữ đúng video. Nút ẩn vẫn lưu lựa chọn.
- Khi dùng nền riêng, ô thu gọn bỏ nền chung để giữ khoảng trống giữa các nút. Khi tắt Video Connectivity hoặc Tách mô-đun, nền nhóm trở lại nếu đã cấu hình. Đổi công tắc không xoá video.
- Các ô dùng cùng tệp có thể dùng chung luồng phát. Giới hạn 15 luồng đồng thời, trong đó tối đa bốn luồng kích thước gốc. Khi máy nóng, bật Giảm chuyển động hoặc vượt giới hạn, một số nền có thể chỉ hiện ảnh tĩnh.

## Kiểm tra bản 112

Chạy `bash Tests/run.sh --host-only`, `python3 Tests/replay31.py`, `python3 Tests/video92.py` và `python3 Tests/language84.py`. Các kiểm tra này dùng mô hình xử lý và tệp H.264 nhân tạo. Chưa thử trên iPhone thật. Nên thử đổi chỗ Wi-Fi và Bluetooth, đổi 1×1 sang 2×1, bật GIF, mở rộng nhóm, đóng rồi mở lại và kiểm tra nền của từng nút.

## Bản 111

Bản 111 phát triển từ SRC 110. Bản này sửa hiện tượng các vòng viền xuất hiện trên màn hình chính khi mới kéo Trung tâm điều khiển. Giữ nguyên các lựa chọn trong Cài đặt.

## Viền Sáng Chuyển Động

- Khi có số liệu tiến độ, viền chờ qua đoạn đầu của thao tác kéo. Đổi hướng và giữ tay giữa chừng dùng cùng đường cong độ sáng. Động tác kéo xuống đơn lẻ và giá trị đích của hoạt ảnh không đủ để bật sáng.
- Trong chuyển cảnh, mỗi nút dùng độ hiện của biểu tượng, GIF thay thế hoặc nội dung bên trong nút nếu có. Lớp cha vẫn chịu trách nhiệm cho độ hiện và vị trí của cả nút. Nếu không đọc được nội dung riêng, viền theo lớp cha và tiến độ chung của bảng.
- Các nút dùng chung một bộ lấy mẫu ngắn trong lúc chuyển cảnh. Khi ngừng kéo, sau khoảng 0,35 giây bộ lấy mẫu dừng và giữ trạng thái vừa đo. Thao tác hủy hoặc đóng bảng vẫn có thể tắt viền ngay. Giữ nguyên cách vẽ mẫu viền, màu, độ dày và tốc độ.
- Không thay đổi Music Plus, cơ chế nhận âm thanh, cách bố trí thanh tua hoặc các thanh chỉnh đã thêm ở bản 110.

## Cách kiểm tra

Chạy bash Tests/run.sh --host-only để kiểm tra mô hình. Tests/release111.c mô phỏng kéo hai chiều, các nút hiện lệch nhau, dừng giữa chừng, đổi hướng và tín hiệu đến muộn. Đây là kiểm thử trên máy tính. Chưa thử trực tiếp trên iPhone.

Sau khi cài, chọn viền hoa và kéo chậm từ góc phải. Dừng khi hình nền vừa mờ. Quan sát các ô tròn, tiếp tục kéo xuống, kéo lên giữa chừng rồi mở lại. Kiểm tra thêm thao tác đóng hẳn, hủy đóng, mở rộng một ô và bật ghi màn hình.

## Bản 110

Bản này được phát triển trực tiếp từ mã nguồn 1.2.6-106. Các thanh chỉnh mới được tạo theo lựa chọn ngay trong hai trang Music Plus. Giữ 100% và 0 pt để dùng kích thước, vị trí và chuyển động của bản 106.

## Phổ Âm Và Thanh Tua → Phổ Âm Thanh

Bật Phổ Âm Thanh, chọn Xung đối xứng, Sấm điện, Hệ mặt trời, Cánh bướm hoặc Gương nhịp. Các thanh chỉnh xuất hiện ngay dưới Hiệu ứng phổ, kể cả khi bật Dùng màu của hiệu ứng. Mục Mặc Định giữ nguyên cột phổ cũ.

Chọn Thu gọn hoặc Mở rộng trong Trạng thái trình phát. Mỗi hiệu ứng nhớ hai bộ giá trị độc lập.

| Thanh chỉnh | Phạm vi | Tác dụng |
|---|---|---|
| Chiều rộng phổ | 50–200% | Co hoặc giãn ngang quanh tâm |
| Chiều cao phổ | 50–300% | Co hoặc giãn dọc quanh tâm |
| Vị trí ngang | −120 đến +120 pt | Số âm sang trái, số dương sang phải |
| Vị trí dọc | −120 đến +120 pt | Số âm lên trên, số dương xuống dưới |
| Biên độ đập | 10–300% | Mức phản ứng của phổ, có nhấn thêm ở đỉnh khi trên 100% |
| Tốc độ đập | 50–200% | Tốc độ chuyển động và phản ứng của phổ. Nhịp nhận từ âm thanh và tốc độ phát nhạc giữ nguyên |

Nhấn **Đặt lại phổ đang chỉnh** để khôi phục sáu giá trị của đúng hiệu ứng và trạng thái đang chọn. Màu, thanh tua và các hiệu ứng khác được giữ nguyên.

## Hiệu Ứng Bìa Album → Hạt Theo Nhịp

Bật Hạt Theo Nhịp và chọn Kiểu Thanh Nhạc. Chỉnh hai thanh Cỡ thanh nhạc bên dưới cho Thu gọn và Mở rộng từ 50% đến 200%. Mỗi kiểu có cặp giá trị riêng. Với Chỉ hiện hạt, hai thanh Cỡ hạt thay đổi kích thước từng hạt mà vẫn giữ đường bay. Đưa về 100% để khôi phục cỡ gốc. Ở Quỹ đạo huyền ảo, Độ nảy theo nhạc và Thời gian một vòng vẫn độc lập với kích thước.

## Kiểm tra sau khi cài

Sao lưu cài đặt trước khi nâng cấp. Dùng một bài có nhịp rõ và đặt Số Hạt lớn hơn 0. Tăng dần kích thước vì hiệu ứng có thể chồng lên chữ hoặc bị cắt ở mép ô. Nếu hiệu ứng không chạy, kiểm tra tín hiệu âm thanh và Giảm chuyển động.

- Thử Sấm điện ở 150% chiều cao, chuyển sang Mở rộng rồi trở lại. Kiểm tra phổ giữ đúng giá trị ở từng trạng thái và thanh tua vẫn kéo được.
- Chuyển sang Gương nhịp rồi quay lại Sấm điện. Thử đổi màu và đặt lại riêng một trạng thái.
- Chọn Quỹ đạo huyền ảo, tăng cỡ thu gọn lên 120%. Kiểm tra mặt trước và sau của quỹ đạo đồng tâm, ảnh bìa giữ nguyên. Chọn Chỉ hiện hạt và thử đổi cỡ.
- Thử tạm dừng, chuyển bài và đóng mở Trung tâm điều khiển. Bản này đã kiểm thử bằng mô hình trên máy tính, chưa chạy trên iPhone thật.

Chạy `bash Tests/run.sh --host-only` để kiểm tra các mô hình. Xem hai tệp Common/Effect110.h và Prefs/Settings.m để đối chiếu cách lưu 82 giá trị mới.

## Bản 106

Năm kiểu hiệu ứng có vùng vẽ riêng. Khi bìa chiếm nhiều chỗ, phổ dùng vùng dưới tên bài bên cạnh bìa. Nếu chưa dịch dọc tên bài, ô thu gọn có thể đẩy tên bài lên để tăng chiều cao phổ. Biên độ từng kiểu phụ thuộc tín hiệu nhạc và diện tích còn trống.

Khi bật phổ, thanh tua ở ô thu gọn thay đổi chiều dài và dịch ngang độc lập với phổ. Dịch dọc thời gian điều chỉnh cao độ thanh tua trong khoảng an toàn, giữ nguyên vị trí hai nhãn thời gian. Các giới hạn tránh chồng lên phần chữ, nút kéo và nút phát. Ô mở rộng dùng bố cục riêng của hệ thống như trước.

Bản 106 biên dịch lại MusicPlus và giữ nguyên mã nhị phân Prefs, tweak và hai trình xử lý âm thanh của bản 105. Chạy `bash Tests/run.sh --host-only` để kiểm tra hình học, nhịp và các chức năng cũ.

## Bản 105


Bật công tắc tổng và mở **Music Plus → Phổ Âm Và Thanh Tua → Phổ Âm Thanh → Hiệu ứng phổ**.
Chọn Mặc Định để dùng cột phổ cũ hoặc chọn Xung đối xứng, Sấm điện, Hệ mặt trời, Cánh bướm, Gương nhịp.
Tắt **Dùng màu của hiệu ứng** để dùng lại Tuỳ Chỉnh, Theo Bìa hoặc Dải Màu. Màu của thanh tua và nút kéo được giữ riêng.

Hiệu ứng lấy mẫu từ bộ đo phổ đang có, dùng chung vòng cập nhật màn hình và tuân theo Giảm chuyển động. Độ mạnh và thời điểm phản ứng phụ thuộc nguồn âm thanh. Video trên trang là mô phỏng. Chưa kiểm thử trên iPhone thật.

Trên Debian 13 x86_64 chạy `bash Tools/linux-build.sh --rootless-only` để build và kiểm tra. Kiểm tra thêm bằng `python3 -B Tests/language84.py`.
Trước khi cập nhật hãy sao lưu cài đặt. Thử đổi kiểu khi đang phát, tạm dừng, tua, chuyển bài, mở rộng, thu gọn, xoay màn hình và đóng mở Control Center. Kiểm tra lại màu cũ, vị trí bìa, hạt tại nút kéo và thanh tiến độ khi chọn Mặc Định.

## Lịch sử bản 104


## Kích thước bìa album

Vào **Music Plus → Kích thước bìa album**. Bật công tắc tổng của ControllCenter Plus để áp dụng.

- **Khi thu gọn** cho phép chọn từ 50% đến 225%. Thanh Kích thước bìa trong Vị Trí Các Thành Phần dùng chung giá trị này. Bản 104 tiếp tục đọc giá trị cũ, với 0,8× tương ứng 100%. Cài đặt cũ được hiển thị làm tròn đến phần trăm gần nhất. Chỉ thay đổi giá trị đã lưu khi bạn điều chỉnh.
- **Khi mở rộng** cho phép chọn từ 50% đến 125%. Trên bảng 350 × 345 pt, ba mức 50%, 100% và 125% lần lượt cho bìa 38, 76 và 95 pt.
- Kéo thanh trượt rồi thả để lưu, hoặc dùng nút − và + để chỉnh từng 1%. **Đặt lại kích thước bìa** đưa cả hai thanh về 100%. Vị trí bìa, GIF, mặt nạ và hiệu ứng không bị đặt lại.
- 100% là kích thước mặc định của Music Plus ở bản 103. Khi thiếu chỗ, kích thước hiển thị được giới hạn để chừa chỗ cho tên bài, thanh tua và các nút. Ví dụ, ô 166 × 166 pt có bìa mặc định 44 pt và không thể phóng đến 99 pt. Mức bạn chọn vẫn được lưu cho bố cục rộng hơn. Tắt Phóng To Theo Bìa Nhịp nếu muốn giữ bìa đứng yên khi phát nhạc.

## Kiểm tra bản 104

Chạy `bash Tests/run.sh --host-only` và `python3 -B Tests/language84.py`. Biên dịch với `bash Tools/build.sh`, sau đó chạy `python3 -B Tests/verify_upgrade104.py 103.deb 104.deb` với đường dẫn gói thật. Bộ kiểm tra so sánh gói được biên dịch bằng cùng công cụ. Chưa thử trực tiếp trên iPhone. Nên sao lưu cấu hình trước khi cài.

Trên thiết bị, đặt hai thanh ở hai mức khác nhau và mở rộng rồi thu gọn ô nhạc. Đổi kiểu thanh nhạc, thử bìa tĩnh và GIF, xoay máy, đóng và mở lại Trung tâm điều khiển. Kiểm tra cả hai giá trị sau khi mở lại Cài đặt. Thử đặt lại và xác nhận các hiệu ứng giữ nguyên.

## Lịch sử bản 103

## Music Plus · Bìa album

Bản này dùng kích thước ban đầu của mô-đun Music Plus trước khi áp dụng hiệu ứng. Music Plus có bố cục riêng. Không đọc trực tiếp kích thước từ trình phát mặc định của Apple. Với cấu hình mặc định, bìa của ô 166 × 166 là 44 pt, ô 263 × 162 và 344 × 166 là 51,2 pt, ô 166 × 256 là 79,2 pt. Bảng mở rộng 350 × 345 dùng bìa 76 pt. Bố cục tự thích ứng theo khung iOS cung cấp.

- Bật hoặc tắt vòng nhịp, thanh nhạc, mặt nạ, ảnh/GIF, vòng tiến độ, xoay bìa hoặc phổ nhạc vẫn giữ kích thước cơ sở. Khi thiếu chỗ, đường vẽ có thể nằm sát hoặc trên viền ảnh. Giữ phần giữa để nhận ra bìa. Biểu tượng nguồn phát né phổ nhạc ở bảng mở rộng thấp.
- **Kích thước bìa** vẫn chỉnh được trong ô thu gọn. Giá trị mặc định là 0,8×. **Phóng To Theo Bìa Nhịp** vẫn phóng tạm thời theo âm thanh khi bật và có đủ khoảng trống. Tắt tùy chọn này để cố định kích thước trong khi phát. Hạt và thanh nhạc vẫn phản ứng theo âm thanh.
- **Kiểu Thanh Nhạc** dùng kiểu chữ nội dung của iOS, hỗ trợ cỡ chữ trợ năng. Giữ 11 lựa chọn, dấu tích và mã lưu. Cài đặt Chữ đậm của iOS vẫn có thể ảnh hưởng đến chữ.
- Bỏ bước phóng bìa cũ và việc thu nhỏ ảnh theo hiệu ứng khỏi luồng hiển thị. Tính số hạt một lần cho cả hai lớp. Bỏ bộ nhớ đệm kích thước trùng lặp và đường truyền độ nảy từ thanh nhạc sang bìa. Giữ các hàm mà bản xem trước và bộ kiểm thử cũ còn sử dụng.

## Kiểm tra bản 103

Chạy `bash Tests/run.sh --host-only` để kiểm tra các mô hình bố cục và tín hiệu. Các kiểm tra Objective-C trên Linux dùng clang và GNU libobjc. Chạy `bash Tests/bar_lifecycle100.sh`, `bash Tests/handoff79.sh`, `bash Tests/layers77.sh`, `bash Tests/spin93.sh` và `bash Tests/corner_panel99.sh`. Sau khi biên dịch với `bash Tools/build.sh`, chạy `python3 -B Tests/verify_upgrade103.py 102.deb 103.deb` bằng đường dẫn thực. Phép so sánh nhị phân yêu cầu cùng bộ công cụ build.

Chưa kiểm tra trực tiếp trên iPhone. Sao lưu cài đặt trước khi cài. Để đối chiếu trên máy, dùng cùng một bài và cùng bố cục, tắt phóng theo nhịp, chuyển qua 11 lựa chọn, bật/tắt phổ, vòng và GIF. So sánh khi mở rộng, khi thu gọn và khi dừng nhạc. Bật phóng theo nhịp để thử riêng rồi tắt trong lúc đang phát. Thử thêm xoay màn hình và Giảm chuyển động.

---

# ControllCenter Plus 1.2.6-102 · Rootless

## Music Plus và ứng dụng phát nhạc

Bản 102 sử dụng Now Playing của iOS cho mọi ứng dụng công bố phiên phát. Không cần chọn tên ứng dụng. Không có bộ lọc mới để nạp mã vào ứng dụng nghe nhạc. Các thiết lập và giao diện tùy chỉnh của bản 101 giữ nguyên.

- Khi ứng dụng chỉ gửi tiến độ hoặc gửi bìa, tên nghệ sĩ và thời lượng ở các thời điểm khác nhau, Music Plus ghép dữ liệu cùng bài để hạn chế khởi động lại hiệu ứng. Khi nhận diện ứng dụng mới, Music Plus yêu cầu kiểm tra lại nguồn âm thanh đang hoạt động.
- Hỗ trợ thêm mã nội dung, tên tác giả, nghệ sĩ album, lời đồng bộ, tiến độ dạng tỉ lệ, dấu thời gian theo mili giây và cờ phát trực tiếp. Nguồn có cờ trực tiếp hiển thị LIVE và tắt tua. Khi không biết thời lượng, mô-đun không tính thời gian còn lại.
- Ưu tiên trạng thái phát do iOS trả về. Nếu thiếu phản hồi, mô-đun có thể dùng tốc độ hoặc tiến độ quan sát được. Khi lệnh phát hoặc tạm dừng bị từ chối, thử lệnh chuyển trạng thái. Một lệnh được hệ thống tiếp nhận vẫn có thể bị ứng dụng bỏ qua.
- Hiệu ứng bám nhạc cần dữ liệu đo âm thanh. Không tạo nhịp giả, không mở micrô, không tự tải lời hoặc ảnh từ mạng. Phát từ xa, nội dung bị hạn chế, ứng dụng thiếu thông tin Now Playing và chế độ Giảm chuyển động có thể giới hạn tính năng. Chưa xác nhận với từng ứng dụng trên iPhone.

## Kiểm tra bản 102

Chạy `bash Tests/run.sh --host-only`. Trên Linux có clang và GNU libobjc, chạy thêm `bash Tests/metadata102.sh`, `bash Tests/lyrics_lifecycle.sh`, `bash Tests/music_transport.sh` và `bash Tests/bar_lifecycle100.sh`. Sau khi build, dùng `python3 -B Tests/verify_upgrade102.py 101.deb 102.deb` với đường dẫn thực để kiểm tra gói cập nhật chỉ thay MusicPlus và số phiên bản. Cần cùng bộ công cụ biên dịch để so sánh tệp nhị phân theo byte.

Trước khi cài thử, sao lưu cấu hình và giữ lại gói 101. Dùng trình quản lý gói trên iPhone đã jailbreak Rootless, sau đó respring. Kiểm tra trên thiết bị bằng cách chuyển qua lại giữa hai ứng dụng, đổi bài, kéo tua, tạm dừng, mở rộng và đóng Control Center, chuyển sang Bluetooth rồi phát một kênh trực tiếp. So sánh dữ liệu với trình phát mặc định của iOS. Kiểm tra cả trường hợp ứng dụng thiếu bìa hoặc lời.

# ControllCenter Plus 1.2.6-101 · Rootless

Dành cho iOS 15 trở lên đã jailbreak Rootless trên arm64 hoặc arm64e. Sao lưu cấu hình và thư viện trước khi cài đè bằng Sileo hoặc Zebra, sau đó respring.

## Quỹ đạo huyền ảo

Vào **Cài đặt → ControllCenter Plus → Music Plus → Hiệu Ứng Bìa Album**. Bật **Hạt Theo Nhịp** và chọn **Kiểu Thanh Nhạc → Quỹ đạo huyền ảo** ở cuối danh sách. Giữ **Số Hạt** lớn hơn 0 rồi phát nhạc. Bản nâng cấp giữ kiểu thanh nhạc đã lưu.

- Hai dải sáng lướt chéo qua bìa, mở thành hai vòng đồng tâm rồi khép lại. Hoa văn tám cánh hiện dần khi hai vòng mở. Chỉ kiểu mới dành thêm khoảng trống cho các dải sáng khi ô nhạc chật.
- **Độ nảy theo nhạc** chỉ hiện ở kiểu này. Mặc định là 125%, phạm vi 50–200%, mỗi bước 5%. Tăng nếu muốn phách mạnh rõ hơn. Hạ khi nghe nhạc có nhiều tiếng gõ liên tục.
- **Thời gian một vòng** điều khiển trục quay chung từ 10 đến 120 giây, mặc định 30 giây. Mỗi lượt mở và khép dài 4,5–8 giây. **Đảo chiều quỹ đạo** đảo cả trục và các đuôi sao. Hai cài đặt này dùng chung với hai kiểu quỹ đạo cũ.
- Khi iOS bật **Giảm chuyển động**, hai vòng ngừng xoay và đổi dáng, độ co giãn theo phách cũng giảm. Hiệu ứng dùng chung nguồn đo nhạc và cơ chế dừng khi đóng Trung tâm điều khiển.

## Mã nguồn và kiểm thử bản 101

- `Common/MysticSignal101.h` đọc biên độ và mức tăng trên 48 dải âm trước khi lọc. `Common/MysticOrbit101.h` tính quỹ đạo, độ sâu, dải sáng và hoa văn. Kiểu mới lưu mã 13 và thêm khóa `ccbMusicMysticGain101`. Mười kiểu cũ giữ nguyên mã.
- Khi đã có SDK và công cụ theo hướng dẫn của dự án, chạy `bash Tools/build.sh` để tạo gói trong `packages/`. Nếu sửa Settings.json, tạo lại danh sách khóa cho phép bằng `python3 Tools/options.py` trước khi biên dịch.
- `bash Tests/run.sh --host-only` bao gồm kiểm tra hình học, nhịp và giới hạn trong `Tests/release101.c`. Trên Linux có clang, libobjc và tệp tiêu đề GNU Objective-C, dùng thêm `bash Tests/bar_lifecycle100.sh` để kiểm tra đổi kiểu, tạm dừng, phát lại và Giảm chuyển động.
- `python3 -B Tests/verify_upgrade101.py 100.deb 101.deb` so sánh gói và mô phỏng cài đè trên dữ liệu mẫu. Thay hai tên tệp bằng đường dẫn thực.
- Chưa thử trên iPhone thật. Khi thử trực tiếp, kiểm tra ô 2×2, 3×2, 4×2, 2×3 và chế độ mở rộng. Thử nhạc nhẹ, đoạn trống dồn, tạm dừng, bật lại, đổi kiểu và xoay máy.

---

## Ghi chú bản 1.2.6-100

## Bật Quỹ đạo kép 360°

1. Vào **Cài đặt → ControllCenter Plus → Music Plus → Hiệu Ứng Bìa Album**.
2. Bật **Hạt Theo Nhịp** và đặt **Số Hạt** lớn hơn 0. Trong **Kiểu Thanh Nhạc**, chọn **Quỹ đạo kép 360°** ở cuối danh sách.
3. Phát nhạc và mở Trung tâm điều khiển. Hai vòng elip màu xanh ngọc và hồng quay đối xứng, phần xa đi sau bìa album và phần gần đi trước bìa. Các thanh ở hai bên phản ứng với cùng dải âm.
4. **Thời gian một vòng** nhận từ 10 đến 120 giây, mặc định 30 giây. **Đảo chiều quỹ đạo** đổi chiều cả hai vòng cùng lúc. Hai tuỳ chọn này dùng chung với kiểu Quỹ đạo 360° cũ. Khi **Giảm chuyển động** của iOS bật, góc hai vòng đứng yên.

## Phạm vi và kiểm tra bản 100

- Chín lựa chọn cũ giữ nguyên mã. Kiểu mới lưu mã 12. Mã vẽ trong `Common/TwinOrbit100.h` dùng lại dữ liệu âm thanh, nhịp cập nhật và hai lớp vẽ của Music Plus. Thanh kích thước GIF 1–300 pt và cách bám góc của bản 99 được giữ nguyên.
- Chạy `bash Tools/build.sh` sau khi thiết lập SDK, clang, ld64, llvm-lipo và ldid. Gói Rootless nằm trong `packages/`.
- `bash Tests/run.sh --host-only` gồm bài kiểm tra đối xứng, độ sâu và tốc độ trong `Tests/release100.c`. Trên Linux có clang, libobjc và các tệp tiêu đề của GNU Objective-C, chạy thêm `bash Tests/bar_lifecycle100.sh` để kiểm tra chuyển kiểu, nghỉ và phát lại bằng giao diện mô phỏng.
- Dùng `python3 -B Tests/verify_upgrade100.py 99.deb 100.deb` với đường dẫn thực để đối chiếu hai gói và thử giải nén đè trên dữ liệu mẫu.
- Chưa thử trực tiếp trên iPhone. Khi thử trên thiết bị, đổi qua lại giữa hai kiểu quỹ đạo ở ô nhỏ và khi mở rộng. Kiểm tra phát lại, đổi bài, tốc độ, đảo chiều, Giảm chuyển động và GIF góc ô nhạc.

---

## Ghi chú bản 1.2.6-99

## Chỉnh GIF góc Music Plus

Vào **Cài đặt → ControllCenter Plus → Music Plus → Bố Cục Trình Phát → GIF Trung Tâm Điều Khiển**.

1. Bật GIF, chọn ảnh nếu chưa có. Tắt **Đặt vị trí thủ công** để ảnh đi theo ô nhạc.
2. Kéo **Kích thước** từ 1 đến 300 pt rồi thả tay để lưu. Nút − và + thay đổi mỗi lần 1 pt. Kích thước là cạnh khung ảnh vuông, bao gồm phần trong suốt có sẵn trong tệp.
3. Mở Trung tâm điều khiển. Tâm GIF bám vào vị trí của bản 98. Ảnh có thể lớn hơn vùng trống ở góc. Phần vượt mép ô bị cắt và phần chồng lên điều khiển được vẽ bên dưới. Để nhìn thấy trọn ảnh, giảm kích thước hoặc chọn ô rộng hơn.
4. Nếu muốn đặt GIF theo màn hình, bật **Đặt vị trí thủ công**. Các giá trị ngang, dọc đã lưu vẫn được giữ.

Bản 99 giữ nguyên tùy chọn và giá trị cũ. Ví dụ, 100 pt đã lưu trên ô 2×2 nay được vẽ ở 100 pt dù trước đây chỉ hiển thị khoảng 36 pt. Không cần nhập lại GIF. Các mục bên dưới phần này là ghi chú lịch sử của từng bản.

## Phạm vi sửa và kiểm tra

- Cách tính chỗ trống, tâm ảnh và bố cục chữ của bản 98 vẫn được dùng. `Common/MusicCorner99.h` tính khung ảnh thật theo thanh kích thước. `MusicPlus/CCPMCornerView.m` tách cách đặt tự động khỏi tọa độ màn hình. `MusicPlus/MusicPlus.m` thêm khung cắt riêng khi cần, nằm trên nền và dưới bìa, chữ, phổ âm, nút nhạc và AirPlay. Khung này không nhận thao tác chạm.
- Tạo DEB bằng `bash Tools/linux-build.sh --rootless-only` hoặc `bash Tools/build.sh` khi đã thiết lập SDK và các công cụ. Chạy `bash Tests/run.sh --host-only` để kiểm tra bố cục và các chức năng liên quan. Các bài thử Objective-C trên Linux dùng Clang và GNU libobjc với `bash Tests/corner_lifecycle.sh`, `bash Tests/corner_panel99.sh` và `bash Tests/recording96.sh`.
- Đối chiếu gói bằng `python3 -B Tests/verify_upgrade99.py 98.deb 99.deb` với đường dẫn thực. Bài thử kiểm tra mọi đường dẫn, quyền tệp, thông tin phiên bản và nội dung hai gói. Chỉ tệp thực thi MusicPlus và ba tệp chứa phiên bản được phép khác nhau.
- Kiểm tra thực tế trên iPhone bằng các mức 1, 35, 50, 51, 100, 150 và 300 pt. Thử đổi 4×2, 3×2, 2×2 và 2×3, xoay máy, chuyển thủ công rồi trở về tự động. Kiểm tra khi kéo mở chậm, hủy đóng, mở rộng, tua, đổi bài, chọn AirPlay, quay màn hình và ẩn khi dừng phát. Các bài thử trên Linux mô phỏng giao diện và không thay thế kiểm tra trực tiếp trên iOS.

---

# ControllCenter Plus 1.2.6-98 · Rootless

Bản 98 dành cho iOS 15 trở lên đã jailbreak Rootless, arm64 và arm64e. Hãy sao lưu cài đặt và thư viện cá nhân, cài đè bằng Sileo hoặc Zebra rồi respring. Giữ lại DEB 97 nếu cần quay về bản cũ.

## GIF góc Music Plus

Trong **Cài đặt → ControllCenter Plus → Music Plus → Bố Cục Trình Phát**, bật **GIF Trung Tâm Điều Khiển** và chọn GIF. Tắt **Đặt vị trí thủ công** để dùng vị trí tự động. Đây là mặc định mới, kể cả khi đã lưu vị trí màn hình ở bản 97. Kích thước và hai tọa độ cũ vẫn được lưu. Bật lại công tắc thủ công để sử dụng chúng và điều chỉnh hai thanh ngang, dọc. Ở chế độ thủ công, ngang 150 và dọc 0% là góc trên bên phải của bảng.

- GIF tự động là thành phần của ô nhạc, di chuyển cùng ô khi kéo, xoay màn hình và đổi kích thước. Ô hẹp có thể thu nhỏ GIF và rút ngắn vùng chữ. Khi mở rộng, GIF chừa chỗ cho AirPlay. Khi bật chế độ ẩn hết lúc không phát nhạc, GIF ẩn theo ô.
- Music Plus bắt đầu đọc GIF khi hệ thống hỏi kích thước hoặc nhận cấu hình. Các yêu cầu đang chờ cùng tệp và cùng độ phân giải dùng chung một lần đọc. Sau khi thu hồi chuỗi hoạt ảnh, một ảnh tĩnh độc lập tối đa 192 × 192 px có thể hiện trong lúc mở lại. Khi có cảnh báo bộ nhớ, ảnh dự phòng có thể bị xóa. Lần đầu sau respring vẫn phụ thuộc tốc độ đọc tệp.
- Chuyển động kéo mở đang tăng sau sự kiện hiện bảng không còn bị coi ngay là vuốt đóng. GIF vẫn được gỡ khi đóng và có thể trở lại khi hủy đóng.

## Kiểm tra

- Dùng `bash Tools/linux-build.sh --rootless-only` trên Debian 13 x86_64. Hai mô phỏng Objective-C riêng dùng Clang và GNU libobjc với `bash Tests/corner_lifecycle.sh` và `bash Tests/recording96.sh`. So sánh hai gói bằng `python3 -B Tests/verify_upgrade98.py 97.deb 98.deb`, thay bằng đường dẫn thực.
- Trên iPhone hãy thử mở lần đầu, kéo chậm, hủy kéo, đóng mở lại sau 6 giây, đổi cả bốn kích thước, đổi vị trí ô, phóng to và thu nhỏ. Kiểm tra cả lúc phát, tạm dừng, quay màn hình, Giảm chuyển động và nguồn điện thấp. Thử đổi GIF, kiểm tra vị trí thủ công rồi tắt công tắc này. Mô phỏng Linux không đo độ trễ hay tốc độ hiển thị thực trên iOS.

---

# ControllCenter Plus 1.2.6-97 · Rootless

Dành cho iOS 15 trở lên đã jailbreak Rootless, arm64 và arm64e. Bản 97 dùng lại mã gói, cấu hình, ảnh và GIF của bản 96. Nên sao lưu dữ liệu trước khi cài đè bằng Sileo hoặc Zebra, sau đó respring.

## GIF trên ô Music Plus

Trong Cài đặt → ControllCenter Plus → Music Plus → Bố Cục Trình Phát → GIF Trung Tâm Điều Khiển, đặt **ngang 150, dọc 0%** để tự bám góc trên bên phải của chính ô Music Plus. GIF đi cùng ô khi mở bảng, đổi vị trí, xoay máy và đổi kích thước. Ô hẹp có thể thu nhỏ GIF để dành chỗ cho bìa, tên bài và nút AirPlay. Các tọa độ khác vẫn là vị trí thủ công theo màn hình.

Bản 97 đọc GIF trên hàng đợi riêng ngay khi nhận cấu hình. Sau 6 giây đóng bảng, bộ nhớ đệm bỏ chuỗi hoạt ảnh nhưng giữ một bản sao riêng của khung hình đầu, tối đa 192 × 192 pixel. Khi mở lại có thể hiển thị ngay ảnh này trong lúc nạp các khung tiếp theo. Đổi GIF hoặc cảnh báo bộ nhớ khi bảng ẩn sẽ xóa bản sao. Lần mở đầu tiên và lần mở sau khi hệ thống thu hồi bộ nhớ vẫn có thể cần thời gian đọc tệp. Nếu thiết lập ẩn ô trống đang bật, GIF vẫn ẩn theo ô khi chưa có nhạc.

## Bìa album

Bản 97 tính kích thước bìa, vùng chữ và GIF theo kích thước thật của ô. Thanh tiến độ, mốc thời gian và các nút điều khiển giữ nguyên vị trí. Khi không gian hạn chế, phổ nhạc có thể thấp hơn. Trong ô dọc, bìa dịch sang trái nếu cần chừa chỗ cho GIF. Bạn vẫn có thể chỉnh kích thước và độ lệch bìa trong Vị Trí Các Thành Phần.

Kích thước bìa mẫu tính bằng pt với tỷ lệ 0,8×, GIF tự động 50 pt, không vòng hay hiệu ứng bìa. Đây là số đo từ hàm bố cục, chưa phải ảnh chụp iOS.

| Ô | Khung mẫu | Bản 96 | Bản 97 | Bản 97 bật phổ |
| --- | --- | --- | --- | --- |
| 2×3 | 166×256 | 93,5 | 106 | 93 |
| 4×2 | 344×166 | 60,4 | 74,7 | 66 |
| 3×2 | 263×162 | 60,4 | 72,9 | 62,1 |
| 2×2 | 166×166 | 51,9 | 61,4 | 52,3 |

## Kiểm tra

- Debian 13 x86_64 dùng `bash Tools/linux-build.sh --rootless-only`. Để so gói dùng `python3 -B Tests/verify_upgrade97.py 96.deb 97.deb` với đường dẫn thực tế.
- Dùng Clang và GNU libobjc cho `bash Tests/corner_lifecycle.sh` và `bash Tests/recording96.sh`. Mô phỏng kiểm tra khung hình đầu trước khi tải xong, đổi GIF, kéo nhanh, giải phóng bộ nhớ và ghi màn hình.
- Trên iPhone, thử mở sau respring, kéo chậm, hủy giữa chừng, đóng trên 6 giây rồi mở lại. Đổi lần lượt bốn kích thước, thử cả hai chiều xoay, bật phổ, chạy bài có tên dài, phóng to và thu nhỏ. Bật ghi màn hình với GIF bìa, sau đó thử trả hai thanh GIF về 150 và 0%.

---

# Lịch sử bản 96

Dành cho iOS 15 trở lên đã jailbreak Rootless. Giữ nguyên mã gói, phụ thuộc và khóa cấu hình của bản 95.

## Hai thay đổi trong Music Plus

- **GIF Trung Tâm Điều Khiển** bắt đầu tải khi bảng sắp xuất hiện. GIF có thể hiện trong lúc kéo xuống ngay khi mô-đun có khung hiển thị và dữ liệu sẵn sàng. Tín hiệu mở ở gần 0 không còn bị coi là thao tác đóng. Khi vuốt lên, GIF vẫn được gỡ khỏi bảng. Nếu hủy đóng, GIF được phép hiện lại.
- **Mặt nạ ảnh bìa tùy chỉnh** dùng đồng hồ cập nhật ảnh trực tiếp khi iOS báo đang ghi hoặc phản chiếu màn hình. Tốc độ mục tiêu là 12 khung/giây, giảm còn 8 khi máy quá nóng. Khi kết thúc ghi, GIF quay lại Core Animation. Giảm chuyển động vẫn giữ ảnh tĩnh theo cài đặt trợ năng.

## Cài đè và kiểm tra trên máy

Sao lưu cấu hình và ảnh trước khi cài. Mở DEB bằng Sileo hoặc Zebra, cài đè lên bản 95 rồi respring.

1. Trong Cài đặt → ControllCenter Plus → Music Plus → Bố Cục Trình Phát → GIF Trung Tâm Điều Khiển, đặt ngang **150** và dọc **0%** để bám góc trên bên phải cụm mô-đun. Các cặp tọa độ khác giữ cách tính theo màn hình của bản 95. Khi iOS chưa cung cấp hình học mô-đun, GIF tạm dùng khung lưới hoặc khung bảng.
2. Kéo chậm, thả giữa chừng, mở lại nhanh, rồi thử lại sau hơn 6 giây. Kiểm tra khi đổi bố cục và xoay thiết bị. Lần đọc GIF đầu tiên vẫn cần thời gian đọc dữ liệu. GIF tuân theo chế độ ẩn khi chưa có nhạc.
3. Chọn GIF làm bìa tùy chỉnh, phát một bài hát, tắt Giảm chuyển động. Thử bắt đầu ghi trước và sau khi mở bảng, phóng to, thu nhỏ, đổi bài, tắt ghi và xem lại video. Kiểm tra thêm khi bật nguồn điện thấp.

## Kiểm thử

Dùng `bash Tools/linux-build.sh --rootless-only` trên Debian 13 x86_64. Sau khi biên dịch, chạy `python3 -B Tests/verify_upgrade96.py 95.deb 96.deb` với đường dẫn thực tế. Hai bài thử bổ sung `bash Tests/corner_lifecycle.sh` và `bash Tests/recording96.sh` dùng Clang và GNU libobjc. Các mô phỏng Linux không đo độ trễ thực tế của SpringBoard.

---

# Lịch sử bản 95

Gói `com.saoqiang.controllcenter` dành cho iOS 15 trở lên đã jailbreak Rootless. Tệp thực thi có arm64 và arm64e. Phụ thuộc gồm MobileSubstrate hoặc gói tương thích, CCSupport và PreferenceLoader.

## Cài đè từ bản 94

Sao lưu cấu hình, ảnh, GIF và gói 94 trước khi cài. Mở bản 95 bằng Sileo hoặc Zebra, kiểm tra phụ thuộc, cài đè rồi respring. Vào Cài đặt → ControllCenter Plus → Music Plus.

- **Bố Cục Trình Phát → GIF Trung Tâm Điều Khiển** chỉ còn thư viện, kích thước và hai thanh vị trí. Mặc định ngang 150 (ngoài cùng bên phải), dọc 0% (trên cùng). Ngang 75 và dọc 50% là chính giữa. Vị trí dùng hai khóa mới nên không lấy lại độ lệch bản 94. GIF, kích thước đã chọn và các chỉnh sửa ảnh nút vẫn được giữ.
- GIF lớn chỉ nằm trong giao diện Trung tâm điều khiển. Khi iOS gửi tín hiệu đóng hoặc người dùng bắt đầu vuốt lên, bản 95 ẩn và gỡ GIF. Khi hủy thao tác, GIF có thể hiện lại. Ảnh cạnh Đổi GIF tạm dừng ở khung hiện tại khi Cài đặt mất trạng thái hoạt động và tiếp tục khi trở lại.
- **Bố Cục Trình Phát → Tùy chọn khác → Ảnh cho từng nút** đã bỏ các khung nền xanh đậm. Chọn ảnh hoặc GIF của từng nút để chỉnh kích thước 50–180% và dịch ngang ±40 pt.
- **Hiệu Ứng Bìa Album → Hạt Theo Nhịp → Kiểu Thanh Nhạc** dùng khoảng trống quanh bìa để vẽ hiệu ứng. Khi tắt vòng nhịp, kích thước bìa bám theo ô album đã chọn. Ở ô hẹp, kích thước còn phụ thuộc vào chỗ trống cho chữ, phổ nhạc và thanh tiến độ. Chỉnh thêm tại Bố Cục Trình Phát → Vị Trí Các Thành Phần → Bìa album.

## Biên dịch và kiểm tra

Trên Debian 13 x86_64 với đủ phụ thuộc, dùng `bash Tools/linux-build.sh --rootless-only`. Công cụ tải SDK và bộ biên dịch theo mã kiểm tra trong tập lệnh. Không kèm SDK trong ZIP. Có thể chạy độc lập các bước sau từ thư mục gốc của mã nguồn.

```sh
bash Tests/run.sh --host-only
bash Tests/check95.sh
python3 -B Tests/verify_upgrade95.py 94.deb 95.deb
python3 -B Tests/verify_overlay.py 95.deb
```

Thay 94.deb và 95.deb bằng đường dẫn tương ứng. Các phép thử trên Linux mô phỏng hình học và chuyển trạng thái. Chưa kiểm thử SpringBoard trên iPhone.

Trên thiết bị, thử ô 3×2 khi bật và tắt vòng nhịp, vòng tiến độ và phổ nhạc. Mở Trung tâm điều khiển từ màn hình chính và từ Cài đặt, vuốt đóng nhanh, vuốt chậm rồi hủy, mở lại liên tục. Kiểm tra GIF không phủ lên ứng dụng bên dưới và ảnh tại Đổi GIF vẫn hiện. Thử lại sau khi đổi GIF, khóa máy và respring.

---

# Lịch sử bản 94

## Bố Cục Trình Phát

- Mở **Tùy chọn khác → Khi chưa có nhạc → Tên hiển thị**. Nhập tên dưới biểu tượng nhạc. Để trống để trở về `saoqiang`.
- Trong **Tùy chọn khác → Ảnh cho từng nút**, chọn ảnh hoặc GIF của một nút để mở hai thanh chỉnh riêng. Kích thước từ 50 đến 180%, vị trí ngang từ −40 đến +40 pt. Vùng bấm vẫn ở vị trí cũ.
- Bật **GIF Trung Tâm Điều Khiển**. Thêm GIF và chạm vào hình trong thư viện để chọn lại. Nhập thêm sẽ giữ những GIF đang lưu. Nút thùng rác xoá GIF đã chọn. Bản 94 chỉ nhận diện được các tệp còn trên máy.

## Hiệu Ứng Bìa Album

- Bật **Hạt Theo Nhịp**, đặt **Số Hạt** lớn hơn 0 rồi mở **Kiểu Thanh Nhạc**. Chọn **Quỹ đạo 360°** để đặt thời gian từ 10 đến 120 giây mỗi vòng, mặc định 30 giây. Có thể đảo chiều. Nếu quỹ đạo dừng, kiểm tra nhạc đang phát và Giảm chuyển động trong Trợ năng.
- Sáu kiểu khác gồm Pháp trận trăng, Sen pha lê, Song ngư, Tinh vân xoắn, Cực quang và Cánh tinh tú. Hình dạng được vẽ theo thời gian và âm thanh. Màu sắc phụ thuộc bìa và lựa chọn trong cài đặt. Nền và ảnh minh hoạ của video V3 không đi kèm gói.
- Giữ Hạt nhạc và Chỉ hiện hạt. Nếu từng chọn Sóng chân bìa, Sóng đôi hoặc Vòm LED, hiệu ứng sẽ về Chỉ hiện hạt.
- Bật **Mặt Nạ Bìa → Loại Mặt Nạ → Tuỳ Chỉnh → Thay bìa bằng ảnh hoặc GIF**. Khi dùng ảnh thay thế, bìa gốc sẽ bị ẩn cả ở vùng trong suốt. Xoá ảnh thay thế để dùng lại mặt nạ cắt bìa.


# ControllCenter Plus 1.2.6-93 · Rootless

Bản thử cho iOS 15 trở lên đã jailbreak Rootless. Giữ mã gói và dữ liệu của bản 92.

## Thay đổi

- Music Plus yêu cầu ưu tiên 120 Hz trên màn hình tương thích, kể cả khi quay. iOS quyết định tần số thực. Giữ các giới hạn khi máy nóng, tiết kiệm pin và Giảm chuyển động.
- Xoay bìa bằng Core Animation. Lưu góc khi tạm dừng và đổi tốc độ. Nếu chỉ xoay bìa, không cần gọi lại luồng giao diện ở từng khung hình. Cuộn chữ và hiệu ứng màu cũng yêu cầu tần số phù hợp.
- Vòng và phổ tính theo thời gian giữa hai khung hình. Giữ các mẫu âm thanh gốc, tránh dựng lại đường vẽ khi chỉ đổi độ sáng. Không tạo dữ liệu âm thanh giả.
- Video nền Music Plus dùng mốc trình chiếu của hệ thống. Khi nhập mới, nguồn tốc độ cao được giữ tối đa 60 fps, kể cả bản nhẹ dành cho quay màn hình. Tệp cũ giữ nguyên. Muốn dùng tốc độ cao hơn cho video từng bị giới hạn ở 30 fps, hãy nhập lại từ bản gốc. Không nội suy video.
- Vào **Âm Lượng Và Độ Sáng → Tùy chỉnh khác → Ẩn Nền Trung Tâm Điều Khiển**. Công tắc mặc định tắt. Chỉ nhắm đến lớp nền gốc của từng ô, gồm cả nền phụ của nhóm 2×3 và ô Kết nối. Giữ icon, chữ, mức thanh, GIF, viền và video đã chọn. Nền vẽ liền vào ảnh của bên thứ ba có thể vẫn hiện.

## Kiểm tra

Sao lưu trước khi nâng cấp. Cài đè gói Rootless và respring. Thử bật rồi tắt ẩn nền, đổi trạng thái, kéo thanh, mở rộng và thu gọn. Kiểm tra Music Plus khi phát, tạm dừng, chuyển bài, quay màn hình và sử dụng bình thường. Dùng Instruments trên thiết bị để đo khung hình. Tần số của tệp quay không phản ánh trực tiếp tần số hiển thị.

Trên Linux, dùng `bash Tools/linux-build.sh --rootless-only`. Khi đã có Clang, GNU libobjc (OBJC_INCLUDE, OBJC_LIB), GCC, Pillow và FFmpeg, chạy `bash Tests/check93.sh 92.deb 93.deb`. Các phép thử mô phỏng không xác nhận được hiệu năng hoặc bố cục thật của SpringBoard.

---

# ControllCenter Plus 1.2.6-92 · Rootless

Bản thử dành cho iOS 15 trở lên đã jailbreak Rootless. Giữ giao diện, các lựa chọn, thư viện và hiệu ứng của bản 91.

## Sáu thay đổi

1. **GIF hai bên** — Trên nút 2×1, hai hình cùng vị trí và kích thước đã chọn được cập nhật trong một lần. Khi có sẵn cặp hình dự phòng, chuyển ngay khi nhận trạng thái mới. Khi cần đọc tệp, giữ cặp hiện tại cho tới khi có đủ kết quả. Cả hai trường hợp đều bỏ qua kết quả của lần chạm đã bị hủy.
2. **Tệp GIF lỗi** — Tự thử lại một lần sau 90 mili giây cho riêng bên bị lỗi. Nếu tệp vẫn hỏng, bên đó trở về biểu tượng gốc. Bên còn lại tiếp tục dùng GIF đã chọn. Mở lại bảng hoặc chọn lại cho phép tải lại.
3. **Bộ nhớ** — Ưu tiên GIF đang hiển thị. Chỉ tải sẵn tối đa hai GIF của một nút khi còn đủ bộ nhớ theo ngân sách của bộ tải. Giải phóng kết quả đã hủy và thu dọn các nút trong một lượt khi đóng bảng.
4. **Video nền** — Khi có cảnh báo bộ nhớ, ưu tiên các nguồn còn hiển thị, kể cả video dùng chung. Sau 20 giây đóng bảng, giới hạn ảnh đệm của các ô phụ ở 8 MiB và giữ các ô chính. Nếu máy ấm hoặc báo thiếu bộ nhớ, giãn thời điểm khởi động các bộ giải mã từ thứ năm trở đi.
5. **Thư viện và theme** — Đọc danh sách, tên GIF và ảnh thu nhỏ ở luồng nền. Tái sử dụng hàng khi cuộn, kiểm tra kết quả đến muộn và hỗ trợ ảnh thu nhỏ 384 px có dung lượng lớn hơn 256 KiB. Giới hạn mềm bộ nhớ đệm ảnh theme ở 12 MiB mỗi tiến trình.
6. **Giao diện và hình ảnh** — Giữ bố cục, màu, tùy chọn, hiệu ứng Glow, Music Plus, cách nhập, thời gian từng khung GIF, độ phân giải và nhịp phát video của bản 91. Không chuyển đổi lại tệp đã nhập.

## Cài thử

Sao lưu cài đặt và thư viện trước khi cài. Giữ gói 91 để có thể quay lại. Dùng trình quản lý gói cài đè DEB 92 rồi respring. Không cần nhập lại GIF, video hoặc theme.

- Thử Khóa xoay 2×1 với bốn GIF khác nhau cho trái, phải, bật và tắt. Chạm ngay khi kéo xuống rồi đổi nhanh nhiều lần. Thử cả trường hợp một bên dùng hình gốc.
- Cuộn thư viện, đổi tên và đổi lựa chọn, trở lại màn hình cài đặt để kiểm tra tên ảnh.
- Mở nhiều video, thử cuộn các ô, thay đổi âm lượng, đóng rồi mở ngay. Thử thêm một lần sau hơn 20 giây.
- So sánh với bản 91 bằng cùng cấu hình. Nếu cần quay lại, cài bản 91 rồi respring.

Tùy bộ nhớ, lần hiển thị đầu tiên hoặc sau khi để bảng đóng lâu có thể cần thêm thời gian đọc tệp. Các giới hạn Giảm chuyển động, nhiệt độ cao và chính sách ảnh thu nhỏ của bản 91 vẫn áp dụng. Theme gộp chữ và biểu tượng vào một ảnh phẳng vẫn cần cắt vùng biểu tượng trên ảnh đó.

## Biên dịch và kiểm tra

Trên Linux x86_64, chạy từ thư mục mã nguồn.

```sh
bash Tools/linux-build.sh --rootless-only
bash Tests/check92.sh 91.deb packages/com.saoqiang.controllcenter_1.2.6-92_iphoneos-arm64.deb 91-SRC.zip
```

Thay 91.deb và 91-SRC.zip bằng đường dẫn đến bản 91. Bộ kiểm thử mở rộng cần Clang, GCC có ASan/UBSan, GNU Objective-C, Python 3, Pillow và FFmpeg. Các bài thử dùng dữ liệu mô phỏng và thư mục cài tạm. Tests/parity92.py so sánh mã hiển thị với bản 91. Cần kiểm tra độ mượt, RAM, nhiệt độ và pin trên iPhone thật.

## Lịch sử

# ControllCenter Plus 1.2.6-91 · Rootless

## GIF riêng khi bật và tắt

Bản thử cho iOS 15 trở lên, tập trung vào nút rộng 2×1 như Khóa xoay. Bản trước khoét hai vùng cố định trên cả cụm hình và chữ của một số chủ đề. Khi chữ di chuyển qua các vùng đó, đường cắt hình chữ nhật có thể lộ ra. Bản 91 chỉ ẩn từng biểu tượng nếu chủ đề tách các lớp. Khi chủ đề thay biểu tượng, bản 91 tìm lại lớp cần ẩn ngay trong lần đổi trạng thái đó. Không thêm nền hay hiệu ứng chuyển tiếp cho GIF.

Khi Trung tâm điều khiển đang mở ở chế độ phát bình thường, chương trình có thể chuẩn bị trước tối đa hai GIF cho trạng thái còn lại của một nút rộng. Ưu tiên Khóa xoay, sau đó là nút rộng vừa dùng. Khi đã sẵn sàng, GIF và thông số vị trí, kích thước của từng bên đổi cùng lúc. Bộ nhớ tạm này được nhả khi đóng bảng hoặc khi iOS cảnh báo thiếu bộ nhớ.

Nếu tệp chưa tải xong, vẫn có thể có một khoảng chờ khi bật lần đầu. Với chủ đề gộp chữ và biểu tượng vào cùng một ảnh phẳng, chương trình vẫn cần cắt vùng biểu tượng trên riêng ảnh đó. Bản này không thay nền, hiệu ứng chữ, thư viện, tệp GIF hay tốc độ phát.

## Cài và thử

1. Sao lưu thiết lập, thư viện GIF và giữ lại DEB 90. Cài đè gói 91 bằng trình quản lý gói, sau đó respring. Không cần nhập lại GIF.
2. Mở Trung tâm điều khiển và thử ngay nút Khóa xoay dạng 2×1. Đổi bật và tắt chậm rồi nhanh. Kiểm tra hai GIF đúng trạng thái, chữ không bị cắt và không có ô vuông lóe lên.
3. Đóng rồi mở lại bảng, thử cả trường hợp chỉ dùng GIF một bên. Khi tắt GIF, biểu tượng gốc cần xuất hiện lại.

## Kiểm tra trên Linux

- Build và kiểm tra gói bằng `bash Tools/linux-build.sh --rootless-only`.
- Chạy `bash Tests/check91.sh 90.deb 91.deb`, thay bằng đường dẫn hai tệp DEB. Cần môi trường kiểm thử của bản 88, gồm cả Clang và GNU Objective-C.
- Các kiểm thử dùng lớp hiển thị mô phỏng và thư mục cài đặt tạm. Chưa kiểm chứng hiển thị trên iPhone thật với từng chủ đề.

## Lịch sử

# ControllCenter Plus 1.2.6-90 · Rootless

Bản thử nghiệm sửa hiện tượng lóe khung vuông khi bắt đầu phát GIF. Với ảnh chứa nhiều khung, chọn vùng hiển thị theo thời điểm phát trước khi gán ảnh. Cập nhật vùng cắt, ảnh và chuyển động cùng lúc, tắt chuyển cảnh ngầm trên lớp GIF. Không bỏ khung đầu trong tệp và không đổi tốc độ phát.

Cài đè bản 89 sau khi sao lưu cài đặt và thư viện, rồi respring. Không cần nhập lại GIF. Thử bật và tắt nhanh nút đang dùng, cả hai bên ô 2×1 và khi vừa mở Trung tâm điều khiển. So sánh với bản 89 bằng cùng GIF và chủ đề. Nếu còn lóe, lưu video và GIF gốc để xác định khung gây lỗi. Chế độ Giảm chuyển động và trạng thái nhiệt cao vẫn có thể giữ ảnh tĩnh.

Build bằng bash Tools/linux-build.sh --rootless-only. Chạy python3 Tests/gif_layer83.py với Clang và GNU Objective-C để kiểm tra lệnh vẽ. Chạy python3 Tests/verify_upgrade90.py 89.deb 90.deb để thử cài đè trong thư mục tạm. Các bài thử mô phỏng chưa xác nhận kết quả hiển thị trên iPhone.

## Lịch sử

# ControllCenter Plus 1.2.6-89 · Rootless

Bản thử nghiệm dành cho iOS 15 trở lên đã jailbreak Rootless. Sao lưu thiết lập, thư mục media và giữ DEB 88 trước khi cài đè. Sau khi cài bằng trình quản lý gói, respring.

## GIF GIF GIF

- Gom các yêu cầu cùng mã GIF, ưu tiên ảnh đang có trong bộ nhớ và gửi kết quả từng nhóm về giao diện ngay khi sẵn sàng. Tệp chưa có trong bộ nhớ vẫn được đọc tuần tự.
- Khi iOS báo áp lực bộ nhớ, ưu tiên bản thu nhỏ sẵn có cho lần đọc mới. Nếu thiếu hoặc không đọc được bản thu nhỏ, thử lại bản đầy đủ. Không thay tệp gốc.
- Bỏ qua các ô không đổi khi tìm lại nút đã gắn GIF. Giữ cách chọn GIF hai bên, thời gian từng khung, khóa cấu hình và thư viện cũ.

## Kiểm tra

Chạy bash Tools/linux-build.sh --rootless-only. Kiểm tra bổ sung trên Linux với Clang và GNU Objective-C bằng python3 Tests/loader89.py và bash Tests/check88.sh. Đối chiếu bằng python3 Tests/verify_upgrade89.py 88.deb 89.deb.

Chưa đo RAM, pin hoặc độ trễ trên iPhone. Nên thử cùng GIF ở hai bên và nhiều GIF khác nhau, đổi nhanh Chế độ tối, đóng mở liên tục, đổi ô 2×1 sang 1×1 rồi trở lại, kiểm tra thanh âm lượng và video nền. Nếu có lỗi, tắt GIF GIF GIF và quay lại gói 88 đã lưu.

## Tài liệu và lịch sử từ bản 88

# ControllCenter Plus 1.2.6-88 · Rootless

## Cài đặt và sử dụng

Gói dành cho iOS từ 15.0 trên thiết bị đã jailbreak Rootless. Giữ bản sao các thiết lập và thư mục media trước khi cập nhật. Dùng trình quản lý gói để cài DEB, kiểm tra MobileSubstrate, CCSupport và PreferenceLoader, rồi respring. Vào Cài đặt › ControllCenter Plus và bật Trung Tâm Điều Khiển.

Ở góc phải phía trên, chọn **Ngôn Ngữ** để dùng tiếng Việt hoặc tiếng Trung giản thể. Để chuyển về tiếng Việt, vào **语言** và chọn **Tiếng Việt**. Thay đổi chỉ áp dụng cho tinh chỉnh. Tên do người dùng đặt, tên bài hát và chuỗi của iOS vẫn dùng ngôn ngữ gốc. Cuối trang chính có liên kết Telegram của saoqiang.

## GIF GIF GIF

Trong **Cài đặt › ControllCenter Plus › GIF GIF GIF**, tìm tên nút cần chỉnh. Có 51 mục với công tắc riêng, gồm sáu nút Kết nối. Danh sách có thể hiện thêm tối đa 13 mô-đun hệ thống mà máy nhận diện được. Một số nút chỉ có trên một số máy hoặc phiên bản iOS. Thêm nút cần dùng trong cài đặt Trung tâm điều khiển của iOS.

### Hai vị trí GIF trong ô Làm đẹp 2×1

Bản 88 nhận diện cả 28 mục trong trang bố cục 2×1. Ô rộng giữ tên, dòng trạng thái, nền, video và viền sáng. Mỗi bên có công tắc và bộ ảnh riêng. Khi nâng cấp, mọi công tắc bên phải đều tắt theo mặc định, nên hình trang trí của chủ đề được giữ lại.

Trong **Cài đặt › ControllCenter Plus › GIF GIF GIF**, tìm tên ô, ví dụ **Chế độ tối**. Đặt ô đó thành 2×1 để xem cả hai vị trí.

| Lựa chọn | Kết quả trên ô 2×1 |
| --- | --- |
| Tắt cả hai công tắc | Dùng hình của chủ đề ở cả hai vị trí |
| Chỉ bật **GIF Chế độ tối** | Thay biểu tượng lớn bên trái |
| Chỉ bật **GIF bên phải · Chế độ tối** | Thay hình nhỏ cạnh dòng trạng thái, giữ nguyên biểu tượng lớn |
| Bật cả hai | Phát hai GIF độc lập trên cùng một ô |

- 13 nút có trạng thái cho phép chọn **GIF mặc định**, **GIF khi bật**, **GIF khi tắt** ở từng bên. Mỗi vị trí chỉ dùng GIF mặc định của chính nó. Nếu cả trạng thái hiện tại và mặc định đều trống, vị trí ấy giữ hình gốc.
- Các nút chỉ thực hiện một thao tác như Camera và Máy tính có một lựa chọn cho mỗi bên. Hình nhỏ chỉ phát khi ô ở bố cục rộng. Cài đặt bên phải được giữ khi đổi sang ô vuông.
- Xem trước dùng chữ và biểu tượng minh họa, có thể hiển thị cả hai GIF. Mỗi GIF có kích thước và độ lệch riêng. Để tránh che nội dung, GIF lớn nằm bên trái mốc 40% chiều ngang. GIF nhỏ nằm trong vùng dưới bên phải, bắt đầu sau mốc 63% chiều ngang.
- Hai mục Truy cập được hướng dẫn cũ và mới dùng chung lựa chọn GIF vì chúng là hai tên cho cùng một chức năng. Ghi chú nhanh có mục riêng khi máy cung cấp nút đó. Thính giác và Âm lượng dùng cài đặt khác nhau.
- Tinh chỉnh có thể xử lý icon và hình nhỏ vẽ riêng hoặc nằm chung với chữ trong một ảnh PNG hay gói hoạt ảnh. Với ảnh gộp, vùng ẩn dựa trên vị trí mẫu của chủ đề. Bố cục khác có thể cần điều chỉnh. Mặt nạ sẵn có của iOS hay tiện ích khác được giữ lại. Nếu có xung đột, vị trí đó có thể không được thay.
- Bản 88 giữ nguyên thư viện, công tắc và vị trí của GIF từ bản 87. Không cần nhập lại các tệp cũ. Chỉ dùng **Xóa** nếu muốn xóa tệp khỏi thư viện chung. Tắt công tắc riêng khi chỉ muốn ngừng dùng một bên.

### Đặt hai GIF cho Chế độ tối

1. Bật **GIF Chế độ tối**. Chọn **GIF khi bật** để đặt hình mặt trăng và **GIF khi tắt** để đặt hình mặt trời, hoặc chọn hai hình khác tùy thích.
2. Chỉnh kích thước và vị trí cho từng hình. Khi chuyển Chế độ tối trong Trung tâm điều khiển, hình thay đổi theo trạng thái mà iOS cung cấp.
3. Nếu chỉ muốn thay hình ở một trạng thái, để trống trạng thái kia. Mục còn trống dùng **GIF mặc định** cùng kích thước và vị trí mặc định của hình đó. Nếu cũng chưa chọn hình mặc định, iOS sẽ hiển thị biểu tượng gốc. Tắt công tắc riêng để tạm ngừng dùng GIF của nút ấy.

Có 27 nút hỗ trợ GIF theo trạng thái. Với nút chỉ mở ứng dụng hay trình quét, chọn một GIF duy nhất. Ví dụ, bật **GIF QR** rồi chọn hình cho nút Quét mã. Với các ô nhiều thành phần như Nhạc và Nhà, GIF nằm ở góc để giữ các nút điều khiển. Khi nâng cấp, lựa chọn GIF cũ được dùng làm mặc định. Các nút Kết nối đã đặt hình riêng sẽ kế thừa công tắc chung trước đây nếu chưa có thiết lập riêng.

### Biểu tượng và chất lượng hình

- Dữ liệu di động và AirDrop có thể dùng hai lớp biểu tượng cho hai trạng thái. Bản 86 xử lý cả hai, kể cả khi iOS tạo lại biểu tượng trong bảng mở rộng. Nền, video, nhãn và thanh mức vẫn theo các thiết lập của bạn. GIF có phần trong suốt giúp nhìn thấy nền bên dưới.
- Nhập lại **GIF gốc** từ Ảnh và chọn bản mới nếu muốn dùng độ phân giải cao hơn. Không cần xóa hình cũ. Bộ nhập giới hạn mỗi khung ở 384 px mỗi cạnh và giữ thời gian của từng khung. Kích thước thực tế còn phụ thuộc vào số khung, ảnh gốc và RAM. Tệp có tối đa 2.000 khung và 64 MiB.
- Ảnh ghép tối đa 2048 × 2048 px trên máy có ít nhất 5 GiB RAM, 1664 × 1664 px trên máy còn lại. GIF lớn có thể kèm bản gọn để giảm áp lực bộ nhớ khi nhiều hình khác nhau cùng chạy. Các ô dùng cùng một tệp chia sẻ dữ liệu. Độ phân giải cao hơn có thể cần thêm RAM và dung lượng lưu trữ.

## Video nền mô-đun

- Bật video và các ô cần dùng, mở **Cài đặt › ControllCenter Plus › Video Trung Tâm Điều Khiển** và chờ vòng xoay biến mất. Tinh chỉnh tạo bản phát mới từ clip đã lưu. Không cần nhập lại video. Quá trình này có thể tạm dừng khi quay màn hình, bật tiết kiệm pin hoặc máy quá nóng.
- Bảng Kết nối ưu tiên clip đã lưu, tối đa 1280 × 720 px. Bản gọn cho các ô có kích thước tối đa 960 × 540 px, hoặc 768 × 432 px trên máy dưới 5 GiB RAM, tối đa 20 khung/giây. Đảo hai chiều với clip dọc. Chọn video có tỉ lệ gần với ô để giảm phần bị cắt khi phóng hình.
- Bản phát cũ vẫn dùng được trong khi chuẩn bị. Giữ lại clip gốc nếu không tạo được bản mới. Chất lượng phát có thể giảm khi tiết kiệm pin hoặc máy nóng. Chưa có số đo pin, nhiệt và tốc độ hiển thị trên iPhone thật.

## Music Plus và chuyển động

- Khi bắt đầu quay, bộ đo chuẩn bị nguồn dự phòng trong 650 ms đầu, đồng thời kiểm tra các khoảng trống tín hiệu từ 42 ms. Quá trình chọn nguồn vẫn kiểm tra độ mới và phiên hoạt động của dữ liệu. Tín hiệu cũ hơn 120 ms không được dùng làm nhịp mới. Nếu iOS không cấp tín hiệu cho bất kỳ nguồn nào, hiệu ứng sẽ giảm dần, không tạo nhịp giả.
- Sau chuyển đổi trạng thái quay, kiểm tra lại đồng hồ hiển thị và tình trạng gắn của ô nhạc. Khi bảng đóng, hủy hoạt động của hiệu ứng. Nhạc bị tạm dừng, Giảm chuyển động và trạng thái nhiệt vẫn được tôn trọng.
- Yêu cầu tối đa 120 Hz cho hiệu ứng nhạc trên màn hình hỗ trợ, tối đa 60 Hz khi bật tiết kiệm pin và tối đa 30 Hz cho phần nhạc khi máy nóng nghiêm trọng. Khi liên tục trễ khung, giảm bóng đổ và chi phí vẽ. Chuyển động của vòng và cột phổ được hiệu chỉnh theo khoảng thời gian giữa các khung.
- Nhịp hiển thị được iOS quyết định. GIF và video giữ thời gian gốc. Yêu cầu hiển thị 120 Hz không tăng tốc bản nhạc hay biến tệp quay màn hình thành video 120 fps.

## 简体中文使用说明

在已越狱的 iOS 15 或更高版本设备上，使用软件包管理器安装 Rootless 版 DEB，安装依赖后重新启动 SpringBoard。进入“设置”› ControllCenter Plus，点按右上角的“Ngôn Ngữ”，选择“Tiếng Trung · 简体中文”，然后开启“控制中心”。

在“GIF GIF GIF”中搜索模块名称。51 个预设项目各有独立开关，其中 27 个支持根据开关状态显示不同的动图。可用模块取决于设备和 iOS 版本。请先在 iOS 的控制中心设置中添加所需的模块。

第 88 版支持 2×1 布局列表中的全部 28 个项目。大图标位于左侧，小装饰图案位于右侧状态文字旁。左右两侧可独立开关，也可以同时播放不同的 GIF。右侧的开关默认关闭。升级后无需重新导入原有动图。

以深色模式为例，在“GIF GIF GIF”中开启“深色模式 GIF”可替换左侧大图标，开启“深色模式 · 右侧 GIF”可替换右侧小图案。只打开右侧开关时，左侧仍显示主题原图标。关闭任一侧的开关即可恢复该侧原有的图案。

13 个具有开关状态的宽模块支持为左右两侧分别选择默认动图、开启时的动图和关闭时的动图。若当前状态未指定动图，该侧将使用自己的默认动图。若连默认动图也未设置，则显示原图案。相机、计算器等操作按钮的左右两侧各可设置一张动图。旧版和新版的引导式访问共用同一组设置。听觉与音量的设置相互独立。

设置中的预览使用示例文字。为避免遮挡文字，两个位置的大小和移动范围均有限制。若图标和文字合并在同一张图片或同一组动画中，插件会根据常见布局遮住对应的图案区域。不同主题的实际位置可能有所不同。若图层已经使用其他蒙版，插件会保留原蒙版并跳过有冲突的替换。右侧动图仅在宽模块上显示。

蜂窝数据和隔空投送按钮保留背景、视频和文字。每帧的边长最高可达 384 像素，实际分辨率取决于原图、帧数和设备内存。多张动图同时播放时，部分动图可能使用节省内存的版本。

打开插件的视频设置页面，等待系统使用已保存的视频生成更清晰的副本。录屏、低电量模式或设备过热时，处理可能暂停。无需重新导入视频。开启低电量模式后，音乐动效的目标刷新率最高为 60 Hz。实际刷新率由 iOS 决定。录屏时，若所有音源同时中断，律动效果会逐渐减弱。

## Build và kiểm tra

Dùng Theos hoặc chạy lệnh sau trên Linux x86_64 với các công cụ tương ứng. Bộ kiểm tra bổ sung cần GNU libobjc, Pillow, Clang và FFmpeg. Chi tiết mô phỏng và giới hạn có trong Tests/verification-88.txt.

```sh
bash Tools/linux-build.sh --rootless-only
bash Tests/check88.sh
# Có thể truyền đường dẫn DEB 83 đến 87 và DEB 88 để so sánh cài đè.
python3 Tests/verify_upgrade88.py /path/to/87.deb /path/to/88.deb
# Để so sánh cùng kịch bản đối với mã nguồn 83 đã giải nén
CAPTURE84=1 bash Tests/live76.sh "" /path/to/source83
```

## Lịch sử các phiên bản trước

# ControllCenter Plus 1.2.6-83 · Rootless

## Cài đặt

Cài đè gói Rootless lên phiên bản 80, 81 hoặc 82 rồi respring. Bật Trung Tâm Điều Khiển trong Cài đặt → ControllCenter Plus. Mở **GIF GIF GIF** ở cuối nhóm **Chức Năng**, ngay dưới **Viền Sáng Chuyển Động**. Bốn công tắc, chín ô và các thông số vị trí giữ nguyên.

**Lưu ý khi nâng cấp từ 81 hoặc 82**. Bản mới phát đủ các khung hình đã lưu. Nếu ảnh gốc dài hơn 120 khung hoặc có khung 10 ms, hãy nhập lại tệp gốc từ Ảnh rồi chọn bản vừa nhập. Các bản trước có thể đã bỏ khung hoặc đổi thời gian khi lưu. Dữ liệu bị mất không thể phục hồi từ bản sao cũ. Tên và vị trí theo ô vẫn có thể chỉnh riêng. Chưa cần xoá bản cũ trước khi thử.

## Phát theo thời gian của ảnh

- Mỗi khung hình có thời lượng riêng. Tweak dùng trực tiếp các mốc thời gian đó cho cả màn hình xem trước và các ô trong Trung tâm điều khiển. Từ bản 83, riêng mục GIF GIF GIF không áp trần 30, 20 hoặc 15 hình/giây. Bật tắt quay màn hình hay nguồn điện thấp không thay lịch phát hoặc khởi tạo lại vòng lặp.
- Nếu thời gian nguồn bị thiếu, bằng 0 hoặc không hợp lệ, trình nhập dùng 100 ms cho riêng khung đó. Khung 10 ms hợp lệ được giữ đúng 10 ms. Với GIF có N khung, hoạt ảnh rời rạc dùng N+1 mốc gồm 0 và 1.
- Tweak đề xuất nhịp hiển thị cho từng hoạt ảnh theo khung ngắn nhất và tốc độ tối đa màn hình báo về, hỗ trợ đến 120 Hz trên màn hình tương ứng. Không ép nhịp chung của thiết bị. Máy có thể điều chỉnh tần số thực theo ứng dụng chủ, năng lượng hoặc nhiệt độ. Tốc độ lấy mẫu của video quay màn hình cũng có thể thấp hơn. GIF chậm không được nội suy thêm hình.
- Khi Trung tâm điều khiển đóng, lớp GIF được gỡ và yêu cầu chờ bị huỷ. Xem trước dừng khi khuất hoặc Cài đặt mất trạng thái hoạt động. Giảm chuyển động và mức nhiệt nghiêm trọng tiếp tục dùng hình tĩnh.
- Tệp nhập mới có thể chứa từ 2 đến 2.000 khung, tối đa 64 MiB và 16 triệu điểm ảnh mỗi khung nguồn. Đến 120 khung dùng bố cục dữ liệu cũ. Từ 121 đến 2.000 khung dùng chung một ảnh ghép có cạnh tối đa 1.024 px, mỗi ô có viền lặp 1 px. Hình dài nhất có thể chỉ còn 20 px mỗi cạnh nên phóng to có thể mờ. Tệp đã xử lý tối đa khoảng 4,01 MiB mỗi GIF. Đây là kích thước dữ liệu, không phải tổng RAM của ứng dụng. Bản 82 không hiểu định dạng ảnh ghép mới.
- Mã nhập ảnh của Music Plus tiếp tục dùng chính sách riêng. Các tệp cấu hình trang, mã nhận dạng gói, thư mục, video nền và bố cục giữ nguyên so với bản 82.

## Kiểm tra mã nguồn

Biên dịch từ thư mục gốc theo Tools/build.sh hoặc Makefile của dự án. Với môi trường Linux có SDK, Clang, GNU libobjc, FFmpeg và Pillow, có thể chạy các lệnh sau. Thay đường dẫn ví dụ bằng tệp hoặc thư mục thật.

```sh
bash Tools/build.sh
bash Tests/run.sh packages/*_iphoneos-arm64.deb
bash Tests/gif82.sh /path/to/nine-samples
python3 Tests/gif_native83.py
python3 Tests/gif_layer83.py
python3 Tests/verify_gif83.py /path/to/v82.deb packages/*_iphoneos-arm64.deb
bash Tests/square53.sh
bash Tests/face37.sh
```

Bộ thử gif82.sh và gif_playback82.c được cập nhật cho thuật toán 83 để giữ lệnh chạy quen thuộc. Xem `Tests/verification-83.txt` để biết phạm vi kiểm tra. Tham khảo tài liệu Apple về [keyTimes](https://developer.apple.com/documentation/quartzcore/cakeyframeanimation/keytimes), [contentsRect](https://developer.apple.com/documentation/quartzcore/calayer/contentsrect) và [ProMotion](https://developer.apple.com/documentation/quartzcore/optimizing-iphone-and-ipad-apps-to-support-promotion-displays).

## Lịch sử phiên bản

Các mức giới hạn FPS và bài mô phỏng video dưới đây chỉ mô tả những phiên bản trước.

---

# ControllCenter Plus 1.2.6-82 · Rootless

**GIF GIF GIF** hiện ở cuối nhóm **Chức Năng**, ngay dưới **Viền Sáng Chuyển Động**. Dòng phụ là **Thêm GIF Vào Trung Tâm Điều Khiển**. Bản này giữ nguyên bốn công tắc, chín vị trí, đường dẫn thư viện và các thiết lập của bản 81. Khi chưa có cấu hình, cả bốn công tắc đều tắt.

## Cài đặt và sử dụng

1. Cài đè gói Rootless 82 lên 80 hoặc 81 và respring. Không cần đặt lại tuỳ chọn hoặc nhập lại GIF đang dùng. Bật **Trung Tâm Điều Khiển** ở trang chính trong Cài đặt → ControllCenter Plus.
2. Cuộn xuống cuối **Chức Năng** và mở **GIF GIF GIF**. Chạm **Nhập** ở góc trên bên phải để chọn tối đa 12 GIF động từ Ảnh. Nhập trong một ô để gán GIF đầu tiên nhập thành công cho ô đó.
3. Bật nhóm cần dùng, chạm tên ô rồi chọn GIF. Chỉnh kích thước 25–400% và dịch mỗi trục trong khoảng ±64 pt. Chọn **Đặt lại** để căn giữa và đặt về 100%. Mỗi ô lưu thiết lập riêng.
4. Dùng **Xem trước** để phóng lớn ô mẫu hoặc **Đổi tên** để sửa tên trong thư viện chung. Chọn **Dùng biểu tượng gốc** nếu chỉ muốn gỡ GIF khỏi một ô. **Xoá** sẽ yêu cầu xác nhận và gỡ bản sao khỏi các ô cùng dùng, vẫn giữ tệp gốc trong Ảnh.

| Công tắc | Phạm vi |
|---|---|
| GIF Connectivity | Máy bay, dữ liệu di động, Wi-Fi, Bluetooth, AirDrop và điểm truy cập cá nhân. Nhấn giữ để thấy những ô iOS đang ẩn. |
| GIF Volume | Âm lượng trên thanh thu gọn, gồm dọc, ngang và 1×1 |
| GIF Brightness | Độ sáng trên thanh thu gọn, gồm dọc, ngang và 1×1 |
| GIF Đèn Pin | Ô đèn pin thu gọn |

Tweak dùng các mô-đun có sẵn. Bảng mở rộng âm lượng, độ sáng, đèn pin và chế độ nhiều đầu ra âm thanh tiếp tục dùng điều khiển hệ thống.

## Những thay đổi về hiệu năng

- Các ô yêu cầu cùng một GIF trong một lượt tải dùng chung dữ liệu hình. Hàng đợi nền đọc lần lượt từng tệp. Kết quả trả về cùng đợt, yêu cầu đang chờ có thể bị huỷ và kết quả cũ bị loại nếu người dùng đổi lựa chọn.
- Khi biểu tượng, vị trí và vùng hiển thị ổn định, tweak tái sử dụng lớp GIF. Vùng cắt chỉ hoạt động khi cần để tránh tràn viền. Ô tách riêng không phát thêm một GIF trên nút gốc đã che.
- Khi đóng Trung tâm điều khiển, tweak bỏ các lớp GIF và huỷ lượt tải chờ. Khung xem trước dừng khi bị cuộn khỏi màn hình hoặc khi Cài đặt mất trạng thái hoạt động. Ảnh thu nhỏ được giải mã ở hàng đợi nền và có giới hạn bộ nhớ đệm.
- Core Animation phát theo thời lượng của vòng lặp đã nhập. Mã GIF không thêm bộ hẹn giờ hoặc CADisplayLink. Giới hạn dưới đây dành riêng cho số lần đổi hình, không thay đổi tốc độ làm tươi màn hình hoặc tốc độ quay video.

| Điều kiện | Cách phát |
|---|---|
| Dùng bình thường | Mục tiêu tối đa 30 hình/giây |
| Quay hoặc phản chiếu màn hình | Mục tiêu tối đa 20 hình/giây |
| Chế độ nguồn điện thấp | Mục tiêu tối đa 15 hình/giây, ưu tiên kể cả khi đang quay |
| Giảm chuyển động hoặc nhiệt độ ở mức nghiêm trọng trở lên | Hiển thị hình tĩnh |

Ảnh có nhịp chậm được giữ nguyên khi từng khung nằm trong giới hạn. Với GIF nhanh, trình phát chọn bớt khung, giữ thời gian vòng lặp và dùng chung mốc thời gian khi chuyển chế độ. Vòng cực ngắn luôn giữ ít nhất hai khung nên có thể vượt mục tiêu. Bộ mẫu 20 hình/giây giữ đủ 40 khung trong 2 giây cả khi dùng bình thường lẫn khi quay. Những con số này mô tả lịch phát, không đo trực tiếp hiệu năng iPhone.

## Kiểm tra lại

Chạy từ thư mục gốc với SDK và công cụ đã cấu hình theo Tools/build.sh. Môi trường Linux kiểm thử bổ sung cần Clang, GNU libobjc và FFmpeg. Thay các đường dẫn ví dụ bằng tệp gốc và thư mục đã giải nén bộ mẫu.

```sh
bash Tools/build.sh
bash Tests/run.sh packages/*_iphoneos-arm64.deb
bash Tests/gif82.sh /path/to/samples
python3 Tests/gif_binding82.py /path/to/unpacked-v81-source
python3 Tests/verify_gif82.py /path/to/v81.deb packages/*_iphoneos-arm64.deb
python3 Tests/verify_gif82.py /path/to/v80.deb packages/*_iphoneos-arm64.deb
bash Tests/square53.sh
bash Tests/face37.sh
```

Bài thử với gói 80 đối chiếu mã băm của MusicPlus gốc và bản 81 do danh sách khoá chung đã thay đổi ở bản 81. Khi so 81 và 82, bài thử so từng byte của MusicPlus, CCPMMixer và CCPMRemote. Xem thêm `Tests/verification-82.txt`. Mã dựng video nằm ở `Preview/ModuleGIF81/demo.cjs` và dùng cấu hình 82.

Các ghi chú tiếp theo là lịch sử các phiên bản cũ. Vị trí menu hiện tại và cách kiểm tra ưu tiên theo phần 82 ở trên.

---

# ControllCenter Plus 1.2.6-81 · Rootless

## GIF GIF GIF

Bản 81 thêm mục **GIF GIF GIF** ngay dưới Music Plus trên trang chính, với dòng **Thêm GIF Vào Trung Tâm Điều Khiển**. Bốn công tắc mới đều tắt khi chưa cấu hình. Tweak sử dụng các ô sẵn có trên máy.

1. Cài đè bản Rootless 81 lên 80 và respring. Vào Cài đặt → ControllCenter Plus, bật công tắc chính **Trung Tâm Điều Khiển** rồi mở **GIF GIF GIF**.
2. Chạm **Nhập** ở góc trên bên phải để chọn tối đa 12 GIF động một lần từ Ảnh. Nếu dùng bộ mẫu, giải nén rồi lưu các GIF vào Ảnh trước. Nhập từ trang chung sẽ thêm vào thư viện. Nhập trong một ô sẽ chọn luôn GIF đầu tiên nhập thành công cho ô đó.
3. Bật nhóm muốn dùng, chạm tên ô rồi chọn ảnh có hình thu nhỏ. Dấu tích cho biết ảnh đang dùng. Mỗi ô nhớ riêng ảnh, kích thước (25–400%) và độ dịch theo hai trục (−64 đến +64 pt). Khung hiển thị cắt phần tràn và giới hạn độ dịch để ảnh còn nằm trong ô. **Đặt lại** đưa kích thước về 100% và căn giữa, vẫn giữ ảnh.
4. **Xem trực tiếp** thay đổi khi kéo. **Xem trước** mở bản phóng to. Đây là hình mô phỏng, kích thước thực tùy bố cục, giao diện và thiết bị. **Đổi tên** đổi tên trong thư viện chung. **Xoá** hỏi xác nhận, cho biết số ô đang dùng, gỡ liên kết và xoá bản sao của tweak. Ảnh gốc trong album được giữ nguyên.
5. Để gỡ riêng một ô, chọn **Dùng biểu tượng gốc** ở cuối danh sách. Tắt công tắc nhóm để tạm ngừng cả nhóm và giữ các lựa chọn.

| Công tắc | Ô trên máy | GIF gợi ý trong bộ mẫu |
|---|---|---|
| GIF Connectivity | Chế Độ Máy Bay, Dữ Liệu Di Động, Wi-Fi, Bluetooth, AirDrop, Điểm Truy Cập Cá Nhân | Jet, Pulse, Aurora, Prism, Orbit, Link |
| GIF Volume | Âm lượng | Echo |
| GIF Brightness | Độ sáng | Solar |
| GIF Đèn Pin | Đèn pin | Beam |

### Phạm vi hiển thị

- Connectivity dùng các nút kết nối mà iOS cung cấp và bố cục tách ô của tweak. Nhấn giữ cụm kết nối để xem những ô bị ẩn ở kích thước thu gọn.
- Âm lượng và độ sáng hỗ trợ ô thu gọn dọc, ngang và 1×1. Đèn pin dùng ô thu gọn. Khi nhấn giữ mở bảng điều chỉnh chi tiết, các điều khiển hệ thống được giữ nguyên. Hoạt ảnh gắn trên lớp hiển thị, không thêm nút nhận chạm.
- Khi đóng Trung tâm điều khiển, tweak gỡ lớp GIF và bỏ qua kết quả tải đã hết hiệu lực. Khi bật Giảm chuyển động hoặc khi hệ thống báo nhiệt độ nghiêm trọng, các ô dùng khung ảnh tĩnh.
- Thư viện riêng ở `/var/mobile/Library/Application Support/ControllCenter Plus/ModuleGIF/<UUID>/` gồm `frames`, `thumb.png` và `name.txt`. Bộ nhập giới hạn 64 MiB, 2.000 khung và 16 triệu điểm ảnh nguồn cho GIF. Bản phát có tối đa 120 khung, cạnh tối đa 120 px và tổng tối đa 720.000 điểm ảnh. Khi giảm số khung, trình nhập cộng thời lượng các khung trong từng nhóm. Ảnh tĩnh bị bỏ qua.
- Các tệp chính gồm `Prefs/ModuleGallery.m`, `Common/ModuleGIF.m`, `Common/ModuleGIFPolicy.h` và `Runtime/ModuleGIFRuntime.m`. Bản này không đi kèm GIF được chọn sẵn.

### Biên dịch và kiểm thử

Chạy từ thư mục gốc. Dùng bộ công cụ được mô tả trong `Tools/linux-build.sh` hoặc dùng Theos theo Makefile. Với môi trường Linux đã cấu hình SDK và trình liên kết, chạy các lệnh sau. Thay đường dẫn đến DEB cũ và thư mục chứa 9 GIF bằng đường dẫn thực.

```sh
bash Tools/build.sh
bash Tests/run.sh packages/*_iphoneos-arm64.deb
python3 Tests/gif_lifecycle81.py
python3 Tests/verify_gif81.py /path/to/v80.deb packages/*_iphoneos-arm64.deb
python3 Tests/gif_samples81.py /path/to/samples
bash Tests/square53.sh
bash Tests/face37.sh
```

Bộ dựng minh họa dùng Node.js, @napi-rs/canvas, FFmpeg với libx264 và phông Inter. Kiểm tra đường dẫn hai tệp phông ở đầu demo.cjs khi chạy trên máy khác. Video mô phỏng thao tác, không phải bản ghi từ iPhone.

```sh
node Preview/ModuleGIF81/art.cjs /tmp/samples81
node Preview/ModuleGIF81/demo.cjs /tmp/demo81.mp4
```

Xem `Tests/verification-81.txt` để biết phạm vi kiểm thử và các bước cần xác nhận trên iPhone. Phần dưới lưu ghi chú theo từng bản cũ.

---

# ControllCenter Plus 1.2.6-80 · Rootless

Bản 80 dành cho Music Plus khi quay màn hình lâu, nhất là lúc chuyển giữa ô nhạc và trình phát mở rộng. Gói giữ nguyên mã định danh, đường dẫn, kiểu hiệu ứng và các tùy chọn của bản 79.

## Cài và kiểm tra trên iPhone

1. Cài đè DEB Rootless lên 1.2.6-79, sau đó Respring. Không cần xóa dữ liệu hoặc đặt lại tùy chọn. Các thành phần âm thanh nằm trong tiến trình đã chạy trước khi cập nhật có thể vẫn dùng mã cũ đến lần nạp lại. Nếu cần kiểm tra đầy đủ, hãy dùng chức năng khởi động lại môi trường người dùng của công cụ jailbreak khi có hỗ trợ.
2. Bật vòng, phổ, hạt và đặt số hạt lớn hơn 0. Kiểm tra chế độ Giảm chuyển động vì chế độ này có thể dừng hiệu ứng. Dùng cùng bài hát, nguồn phát, đầu ra âm thanh, độ sáng và nền video khi so sánh.
3. Thử bắt đầu quay trước khi mở Trung tâm điều khiển và thử lượt khác khi trình phát đã mở rộng. Chuyển qua lại giữa hai kích thước, đổi bài, tạm dừng, phát tiếp. Thử đoạn nhạc có tiếng liên tục trong 15–20 phút nếu máy cho phép.
4. Nếu vòng hoặc phổ đứng, giữ nguyên chế độ đó ít nhất 5 giây. Trong vòng 5 phút, vào Cài đặt → Music Plus → Tín hiệu gần nhất. Xem lần lượt **Quay · Thu gọn** và **Quay · Mở rộng**. Số mẫu mới/giây đếm các lần đo khác thời điểm từ nguồn được chọn. Một mẫu đọc lại nhiều lần chỉ được tính một lần. Chỉ số này không đo FPS. Dấu ✓ cho biết lớp tương ứng vừa được cập nhật trong 0,6 giây gần nhất. Đoạn nhạc lặng hoặc hình dạng không đổi có thể không cần vẽ lại.

## Thay đổi chính

- **Vòng và phổ.** Khi quay, bắt đầu kiểm tra nguồn dự phòng nếu mẫu chính chậm từ 64 ms hoặc liên tục đến thưa. Sau một khoảng ngắt dài, chờ hai khoảng nhận đều trước khi ưu tiên lại nguồn chính. Nếu chỉ còn một nguồn hợp lệ, giữ nguồn đó. Mẫu cũ đến muộn không thể ghi đè mẫu mới hơn. Quá 120 ms, dữ liệu hết hiệu lực. Khi mọi nguồn đều im, hiệu ứng giảm dần và không tạo nhịp giả.
- **Nhịp nhận âm thanh.** Bù sai lệch thời điểm giữa các lần gọi, tránh bỏ liên tiếp mẫu hợp lệ do hai bước cùng giới hạn tốc độ. Bộ trộn vẫn dùng một ô đệm cùng lịch phát có sẵn. Không thêm lịch đánh thức, nguồn thu hoặc thay đổi phiên âm thanh của ứng dụng.
- **Hạt.** Nếu va vào vùng phổ, mép ô hoặc huy hiệu, hạt mới có thêm hướng để thử. Nếu hạt cuối bị cắt trong lúc vừa xuất hiện, có thể dùng lại một vị trí khi vẫn có tín hiệu. Giữ giới hạn 1–50 hạt theo lựa chọn. Mức 0 tiếp tục tắt hạt.
- **Tải vẽ.** Vẫn tính diễn biến của cả 72 điểm và độ nảy theo thời gian. Chỉ làm mượt hình dạng tại bước hiển thị cuối cùng, bỏ bước này nếu vòng tắt. Các cột phổ vẫn theo tín hiệu ngay cả khi phần trên bị che, nhưng chỉ dựng lại đường vẽ khi phần nhìn thấy thay đổi đủ ngưỡng hoặc bố cục cần cập nhật. Giữ mục tiêu 30 lần/giây khi quay và 20 khi iOS báo nhiệt cao.

## Dữ liệu và giới hạn kiểm thử

Xem Tests/verification-80.txt để đọc kết quả. Tests/results-2B-80.txt lưu 40 mốc của lần chạy chính. Tests/sources-2B-80.txt tách kết quả chọn nguồn theo chế độ xem. Tests/music-results-80.txt ghi các bài thử riêng với mã Objective-C, bộ trộn, FFT, thời gian nhận, va chạm hạt và phép tính vòng.

Một lượt trong 2 tỷ lượt là một bước hiển thị mô phỏng cho cả hai bản, có cùng đầu vào. Các dòng dữ liệu phổ được chuẩn bị sẵn. Phần đọc iOS, giải mã âm thanh, truyền gói và dựng hình trên thiết bị không chạy 2 tỷ lần. Các bài kiểm thử Linux không đo được pin, nhiệt độ, độ trễ hình ảnh hay FPS của iPhone. Số lượt mô phỏng không dự đoán tỷ lệ lỗi khi dùng thực tế.

## Chạy lại

Dùng Linux, Python 3, GCC với OpenMP, Clang và GNU libobjc. Có thể đặt OBJC_INCLUDE và OBJC_LIB nếu cần. Thư mục ../src79 bên dưới là cây nguồn bản 79 đã giải nén. Có thể bỏ đối số này ở music80.sh và bỏ --baseline ../src79 trong verify80.py nếu chỉ có bản 80.

```sh
bash Tests/music80.sh ../src79
bash Tests/run.sh --host-only
bash Tests/album_sanitize.sh
bash Tests/checkGeometry80.sh
bash Tests/benchVisual80.sh
python3 Tests/verify80.py --baseline ../src79
```

Chạy lại phép so sánh dài bằng các lệnh sau. Đổi OMP_NUM_THREADS theo máy. Với bài thử nhanh, có thể truyền 20 vào pairs80.sh để chạy 1 triệu cặp. Bài thử nhanh không dùng cho bộ xác minh 2 tỷ.

```sh
OMP_NUM_THREADS=9 bash Tests/pairs80.sh > /tmp/ccpm-pairs80.txt
python3 Tests/breakdown80.py /tmp/ccpm-pairs80.txt > /tmp/ccpm-sources80.txt
python3 Tests/verify80.py --pairs /tmp/ccpm-pairs80.txt --sources /tmp/ccpm-sources80.txt
```

Để dựng gói, đặt SDKROOT và LD64 theo hướng dẫn trong Tools/build.sh rồi chạy các lệnh sau.

```sh
bash Tools/build.sh
python3 Tests/verify_package.py packages/com.saoqiang.controllcenter_1.2.6-80_iphoneos-arm64.deb
python3 Tests/verify_overlay.py packages/com.saoqiang.controllcenter_1.2.6-80_iphoneos-arm64.deb
```

## Lịch sử phiên bản

# ControllCenter Plus 1.2.6-79 · Rootless

Bản 79 tập trung vào vòng nhịp quanh bìa, hạt theo nhịp và phổ âm thanh trong Music Plus khi quay màn hình hoặc đổi giữa ô thu gọn và trình phát mở rộng. Cài đè DEB Rootless lên bản 78 rồi Respring một lần. Gói giữ nguyên mã định danh, tùy chọn, đường dẫn tài nguyên và các thư viện của bản 78. Không cần gỡ bản cũ hay xóa dữ liệu.

## Những chỗ đã sửa

- Kiểm tra cả 72 dải âm của bộ trộn và 64 dải đã chuẩn hóa từ FFT trực tiếp. Khi các gói có thời gian mới nhưng dải âm lặp lại, ưu tiên một nguồn đo khác đang thay đổi nếu có. Giữ âm đều khi đó là nguồn duy nhất còn mới. Mẫu quá 120 ms hết hiệu lực. Không dùng BPM hay đồng hồ để tự tạo nhịp.
- Dùng cùng gói âm thanh cho vòng, hạt và phổ trong một lượt vẽ. Khi quay với nguồn bộ trộn, phổ thường tận dụng 72 dải sẵn có. Mỗi dải đều được tính vào cột, kể cả khi chỉ một dải có tín hiệu. Phân bố chiều cao cột khi quay có thể khác nhẹ. Kiểu hiệu ứng bìa cần 48 dải và RMS vẫn giữ chế độ riêng.
- Khi đổi cửa sổ, dừng lịch vẽ ngay. Cho phép giữ trạng thái hiệu ứng tối đa 120 ms để chuyển tiếp. Nếu đóng thật, dừng đọc và xóa trạng thái. Không chèn vòng nghỉ giữa các lượt đổi kích thước khi đang có nhịp. Nhận lại ảnh của cùng bài chỉ cập nhật giao diện. Đổi bài sẽ xóa hiệu ứng cũ kể cả khi hai bài dùng chung ảnh.
- Gắn lại các lớp vòng, hạt, phổ và mặt nạ bị tách hoặc ẩn. Hạt mới thử hướng khác nếu chạm mép, vùng phổ hoặc biểu tượng ứng dụng. Khi chỉ dùng một hạt, có thể đặt lại hạt vừa bị cắt trong giai đoạn hiện dần nếu tín hiệu vẫn đủ mạnh. Giữ giới hạn số hạt đã chọn.
- Gộp các nét cong của kiểu quỹ đạo. Khi quay ở chế độ mở rộng và iOS báo máy bắt đầu ấm, giảm số lần vẽ phần quỹ đạo phía sau bìa. Vòng, hạt phía trước và phổ tiếp tục chạy theo lịch chung. Vẫn dùng mục tiêu 30 lần mỗi giây khi quay và 20 khi iOS báo nhiệt cao. Đây là mục tiêu lập lịch.

## Kiểm tra trên iPhone

1. Bật Music Plus, vòng nhịp, hạt và phổ. Đặt số hạt lớn hơn 0. Giảm chuyển động của iOS sẽ tạm dừng các hiệu ứng.
2. Phát một bài có đoạn nhạc rõ. Bắt đầu quay trước khi mở Trung tâm điều khiển, rồi thử bắt đầu quay lúc đang mở. Giữ từng chế độ ít nhất 5 giây, mở rộng và thu gọn vài lần, tạm dừng, đổi bài và tiếp tục. Thử phiên 15–20 phút khi máy ở nhiệt độ bình thường. Dừng nếu máy báo quá nhiệt.
3. Nếu thấy hiệu ứng đứng, giữ nguyên chế độ đó thêm 5 giây. Trong 5 phút tiếp theo, mở trang Music Plus trong Cài đặt, tìm **Tín hiệu gần nhất** và xem **Quay · Thu gọn** hoặc **Quay · Mở rộng**. Dấu ✓ ghi nhận lớp vừa cập nhật trong 0,6 giây gần nhất. Tần suất ở đây đo số lần cập nhật của ô nhạc. Đoạn im lặng cũng có thể làm tăng thời gian không có phổ.
4. Để so sánh nhiệt hoặc độ mượt, giữ nguyên bài, ứng dụng, đầu ra, nền video, độ sáng và thời gian quay giữa hai bản. Kết quả kiểm thử trong ZIP được đo trên Linux. Chưa đo nhiệt độ, pin, FPS hay độ ổn định của các nguồn riêng của iOS trên thiết bị thật.

## Kiểm thử và dựng lại

Chi tiết và giới hạn đo nằm trong Tests/verification-79.txt. Bộ thử Music Plus tự tạo âm thanh tổng hợp 12 giây rồi lặp lại. Có thể truyền đường dẫn tới cây nguồn 78 đã giải nén làm đối số đầu tiên cho Tests/music79.sh để đối chiếu. Các thử nghiệm Objective-C cần Clang và GNU libobjc trên Linux. Nếu cần, chỉ định OBJC_INCLUDE và OBJC_LIB. Khi dựng DEB cần SDKROOT và LD64 cùng bộ công cụ ghi ở đầu Tools/build.sh.

```sh
bash Tests/music79.sh
bash Tests/run.sh --host-only
bash Tests/album_sanitize.sh
cc -O3 -march=native -std=c11 Tests/bench79.c -lm -o /tmp/ccpm-bench79
/tmp/ccpm-bench79
bash Tools/build.sh
python3 Tests/verify_package.py packages/com.saoqiang.controllcenter_1.2.6-79_iphoneos-arm64.deb
python3 Tests/verify_overlay.py packages/com.saoqiang.controllcenter_1.2.6-79_iphoneos-arm64.deb
```

## Ghi chú các bản trước

# ControllCenter Plus 1.2.6-78 · Rootless

Bản 78 thay cách vẽ nền trắng trong cụm 2×3 và bổ sung nguồn phổ thật cho Music Plus. Cài đè bản 77 rồi Respring để SpringBoard nạp bản mới. Gói giữ mã định danh, cài đặt, bộ sưu tập ảnh và video. Gói không tự khởi động lại dịch vụ âm thanh. Phần thay đổi riêng của MediaRemoteUI có hiệu lực khi tiến trình đó nạp thư viện mới. Định dạng yêu cầu cũ vẫn được hỗ trợ.

## Thay đổi

- Trong nhóm 2×3, dùng lớp cắt và nét viền riêng. Không ghi lại kích thước hoặc đường viền của nền gốc. Khi iOS thay nền hoặc tách nhóm, chỉ tháo lớp do nhóm tạo. Giữ hoạt ảnh chữ, biểu tượng và vùng bấm.
- Khi nguồn chính ngừng gửi phổ, Music Plus có thể nhận các dải tần do iOS phân tích trực tiếp trong SpringBoard. Chỉ mở đường nhận này khi cần. Lưu một cửa sổ tần số mới nhất, từ chối dữ liệu quá 120 ms và xóa khi dừng. Không đọc micro, phát nhạc nền phụ hay tạo nhịp giả. Gói không lọc theo ứng dụng phát. Hiệu ứng vẫn cần iOS cấp mức âm trên đường phát đang dùng.
- Tách lịch sử mức đỉnh của FFT và dãy biên độ. Khi quay, báo trạng thái cho MediaRemoteUI qua kênh riêng có thời hạn, thử lại sớm sau một lần mất tín hiệu và giữ cơ chế giãn cách khi không có dữ liệu. Gộp thông báo ngoài luồng chính. Chỉ giảm tần suất đổi màu hạt khi cần tiết kiệm tài nguyên, giữ cập nhật vị trí và phân tích theo nhịp vẽ.
- Mục Tín hiệu gần nhất bổ sung nguồn phổ gần nhất, số lần cập nhật mỗi giây và thời gian liên tiếp chưa nhận được phổ khác 0 cho từng chế độ quay. Tốc độ cập nhật phản ánh các lần lấy dữ liệu của ô nhạc, không phải số khung hình video. Đoạn nhạc im lặng cũng có thể khiến bộ đếm chờ tăng.

## Kiểm tra trên iPhone

1. Bật nhóm 2×3 với Khóa định hướng và Ghi màn hình. Thử tắt nhóm khi khóa đang bật và khi khóa đang tắt. Ô riêng cần có nền trắng sát mép như các ô còn lại khi được chọn.
2. Phát nhạc trên YouTube, Telegram và ứng dụng khác. Thử có và không có quay màn hình, thu gọn rồi nhấn giữ để mở rộng. Giữ từng trạng thái ít nhất 5 giây. Thử cả một phiên quay 5–10 phút có video nền, đổi bài và đổi đầu ra nếu có.
3. Nếu có hiện tượng đứng, để nguyên ô nhạc 5 giây rồi xem Tín hiệu gần nhất trong cài đặt Music Plus. Đối chiếu đúng dòng Quay · Thu gọn hoặc Quay · Mở rộng. Khi iOS không gửi phổ, hiệu ứng về trạng thái nghỉ. Dữ liệu chẩn đoán hết hạn sau 5 phút.

## Kiểm thử có thể chạy lại

Đọc Tests/verification-78.txt để xem điều kiện mô phỏng. Các phép thử chạy trên máy phát triển, chưa đo trực tiếp hiệu năng, pin, nhiệt hoặc khả năng phân phối dữ liệu từ iOS trên điện thoại. Tests/selection78.sh và Tests/live76.sh cần GNU libobjc. Bản ZIP không kèm nội dung nhạc cá nhân. Khi chạy không truyền tệp WAV, thiết bị thử dùng dữ liệu kiểm thử do bộ thử tạo.

```sh
bash Tools/build.sh
bash Tests/run.sh --host-only
bash Tests/selection78.sh
bash Tests/live76.sh
bash Tests/layers77.sh
bash Tests/album_sanitize.sh
python3 Tests/verify_package.py packages/*.deb
```

## Ghi chú các bản trước

# ControllCenter Plus 1.2.6-77 · Music Plus Rootless

Bản 77 kế thừa bản 76, giữ nguyên mã gói, kích thước bìa, cấu hình và thư viện ảnh, video. Cài đè DEB Rootless rồi Respring để nạp lại ô nhạc. Ô nhạc có thể so sánh dữ liệu từ bản cũ của MediaRemoteUI ngay khi mở. Phần cập nhật bên trong MediaRemoteUI và bộ trộn có hiệu lực khi các tiến trình đó nạp thư viện mới. Gói không tự dừng tiến trình hay gửi lệnh phát, tạm dừng để khôi phục hiệu ứng.

## Kiểm tra trên iPhone

1. Bật Nhịp quanh bìa album, Hạt theo nhịp với số hạt lớn hơn 0 và Phổ âm thanh. Giảm chuyển động có thể tạm dừng hiệu ứng.
2. Phát nhạc, thử giữ ô nhạc thu gọn và mở rộng ít nhất 5 giây mỗi lần. Lặp lại khi đang quay. Thử bật hoặc tắt quay giữa lúc vuốt.
3. Trong 5 phút, xem Cài đặt → ControllCenter Plus → Trung Tâm Điều Khiển Music Plus → Tín hiệu gần nhất. Có thể xem riêng Thu gọn, Mở rộng, Quay · Thu gọn và Quay · Mở rộng. Mỗi dòng chỉ xuất hiện nếu đã có lượt đo đủ dài ở chế độ tương ứng. Tắt tuỳ chọn nào thì tên hiệu ứng đó không xuất hiện.
4. Dấu ✓ cho biết lớp vẽ đã được cập nhật trong 0,6 giây cuối của lượt đo. Dấu – cho biết chưa ghi nhận cập nhật trong khoảng đó. Một đoạn lặng hay một âm kéo dài cũng có thể cho kết quả này. Chỉ báo không đo điểm ảnh thực tế, nhiệt độ hay FPS của hệ thống.

## Đường tín hiệu

- Bộ nhận so sánh 64 dải âm của MediaRemoteUI, tách riêng thời gian gói đến và thời gian phổ thay đổi. Khi dữ liệu lặp ít nhất 200 ms lúc quay hoặc 480 ms lúc dùng thường, Music Plus kiểm tra nguồn trực tiếp. Nếu có mẫu mới thì ưu tiên mẫu đó. Phổ ổn định còn hợp lệ vẫn được giữ nếu không tìm được nguồn khác. Gói quá 120 ms không được dùng làm tín hiệu mới.
- Khi nguồn trực tiếp đã ổn định và kênh phụ đang nghỉ, khoảng trống trên 64 ms sẽ kích hoạt việc kiểm tra lại trước khi mẫu cuối hết hạn. Chờ 450 ms ổn định trước khi cho kênh phụ nghỉ tiếp. Đóng bảng sẽ ngừng yêu cầu.
- Bộ đọc trực tiếp tách dữ liệu của bộ điều khiển và bộ phân tích. Dãy cũ từ giao diện không chặn dãy đang thay đổi của bộ phân tích. Đổi trạng thái quay, đầu ra hay hoàn tất chuyển giao diện có thể đánh thức lại nguồn đang chờ.
- Ở tiến trình MediaRemoteUI, hai nơi nhận dãy biên độ có hai bộ nhớ so sánh riêng. Việc gán đi gán lại cùng một dãy không làm mới tín hiệu. Phép đo FFT thực vẫn được chấp nhận, kể cả khi âm ổn định. Bản 77 không phát nhịp từ đồng hồ hoặc BPM.
- Bộ trộn giữ ưu tiên cho định dạng vừa được dùng để tránh mất dữ liệu khi hệ thống tạo nhiều bộ trộn mới. Bộ nhớ có giới hạn 64 mục. Đường PostRender không thêm khoá chờ hoặc truy vấn định dạng.
- Lúc chuyển cửa sổ, ngừng vẽ ngay và giữ đăng ký tối đa 450 ms trong khi quay hoặc đổi kích thước. Bỏ qua bố cục 0 tạm thời trong chuyển cảnh. Tận dụng lần kiểm tra đang có để sửa lớp vẽ hoặc mặt nạ bị tách, không thêm đồng hồ chạy nền.

## Dựng và chạy lại

Các thử nghiệm dùng Linux, SDK iPhoneOS 16.5, Clang, ld64, llvm-lipo, ldid và dpkg-deb. Xem đầu tệp Tools/build.sh để thiết lập SDKROOT và LD64. Bài kiểm tra Objective-C cần GNU libobjc trên Linux.

```sh
bash Tools/build.sh
bash Tests/run.sh --host-only
bash Tests/album_sanitize.sh
bash Tests/layers77.sh
python3 Tests/cache77.py
python3 Tests/status77.py
bash Tests/live76.sh
# Với cây mã nguồn 76 và WAV mono 24 kHz 16-bit đã chuẩn bị riêng
python3 Tests/cache77.py ../v76
CCPM_TEST_TRACE=old.txt bash Tests/live76.sh input.wav ../v76
CCPM_TEST_TRACE=new.txt bash Tests/live76.sh input.wav
```

Các tệp mô phỏng dùng lại mã sản phẩm với đồng hồ, thông báo, cửa sổ, bộ trộn và MediaControls giả lập. Kết quả ở Tests/verification-77.txt. Không kèm bản ghi âm hoặc ảnh chụp trong ZIP. Khả năng lấy dạng sóng phụ thuộc phiên bản iOS, ứng dụng, tuyến âm và trạng thái nạp thư viện. Chưa đo trên iPhone thật.

---

## Lịch sử từ bản 76

# ControllCenter Plus 1.2.6-76 · Music Plus Rootless

Cài đè gói Rootless lên bản 75 rồi **Respring một lần** để nạp lại ô Music Plus. Giữ nguyên thư viện nền, các khoá cài đặt và mã gói `com.saoqiang.controllcenter`. Bản 76 tự thử nguồn âm trực tiếp trong ô nhạc, không yêu cầu Reboot Userspace để bắt đầu thử. Gói không tự khởi động lại tiến trình âm thanh và không tự phát lại bài đã dừng.

## Cách kiểm tra ngay khi quay

1. Bật Nhịp quanh bìa album, Hạt theo nhịp và Phổ âm thanh. Chọn số hạt lớn hơn 0. Chế độ Giảm chuyển động sẽ tạm ngưng hiệu ứng động.
2. Phát đoạn có tiếng, mở Trung tâm điều khiển, bắt đầu quay rồi mở lại ô nhạc trong ít nhất 5 giây. Nhấn giữ để mở rộng, thu gọn, sau đó dừng quay. Thử thêm một lượt mở ô nhạc khi đã quay sẵn.
3. Trong vòng 5 phút, vào Cài đặt → ControllCenter Plus → Trung Tâm Điều Khiển Music Plus → **Tín hiệu gần nhất**. Dòng **Khi quay màn hình** lưu riêng kết quả khi đang quay, kể cả khi sau đó đã mở lại ô nhạc. Bản 76 chỉ lưu mã trạng thái và thời điểm.

| Dòng trạng thái | Ý nghĩa |
|---|---|
| Đã nhận dạng sóng trực tiếp trong Music Plus | Nguồn trong ô nhạc đã có mẫu mới. Không cần thao tác thêm để dùng nguồn này. |
| Đã nhận phổ từ bộ trộn hoặc MediaRemoteUI | Một trong các kênh liên tiến trình đang hoạt động. |
| Đã mở nguồn trực tiếp, đang chờ mẫu âm mới | Hệ thống có đối tượng dạng sóng nhưng chưa trả dãy biên độ thay đổi. Ô nhạc tự thử lại trong khi mở. |
| Chưa nhận được phổ từ hệ thống hoặc nguồn trực tiếp | Thử cùng bài qua loa iPhone để phân biệt với đầu ra ngoài. Ghi lại tên ứng dụng, phiên bản iOS và dòng khi quay để kiểm tra tương thích. |

Thông báo cũ “Tiến trình âm thanh chưa phản hồi” chỉ cho thấy ô nhạc không nhận được phản hồi kịp thời. Có thể tiến trình chưa nạp phần mở rộng hoặc đường truyền trạng thái gián đoạn. Respring nạp lại giao diện. Tiến trình âm thanh đã chạy từ trước có thể chỉ nhận thư viện mới khi chính nó được nạp lại. Kênh trực tiếp dùng API riêng của MediaControls, tuỳ phiên bản iOS và đầu ra. Nếu không có nguồn hợp lệ, hiệu ứng về trạng thái nghỉ và chờ tín hiệu thật.

## Những phần thay đổi so với bản 75

- `MusicPlus/CCPMMeter.m` ưu tiên nguồn đang có phổ. Khi quay, sau khoảng trống từ 64 ms sẽ thử lấy trực tiếp, ở chế độ thường là 120 ms. Mốc này là ngưỡng bắt đầu thử. Thời điểm có dữ liệu còn phụ thuộc iOS. Nguồn phụ được thu hồi khi nguồn chính ổn định. Tắt khi đóng bảng.
- `MusicPlus/CCPMLocalWave.m` đọc dãy biên độ số của MediaControls trên nhịp vẽ hiện có. Chờ dữ liệu thay đổi trước khi chấp nhận và bỏ mẫu cũ quá 120 ms. Chỉ bật hiển thị trên bộ điều khiển do Music Plus tạo. Không ghi âm bằng micro, không tạo phiên phát nhạc và không dùng BPM để bù mẫu thiếu.
- `Audio/CCPMMeasured.h` tránh để gói FFT im lặng chiếm quyền ưu tiên của tín hiệu có tiếng. `Audio/CCPMMixer.m` kiểm tra số kênh và số byte khi cách xếp mẫu thay đổi trước thông báo định dạng. Kênh đánh thức dự phòng kiểm tra yêu cầu còn hiệu lực.
- `Common/CCPMAlbumLayout76.h` tăng kích thước bìa theo chỗ trống và dành chỗ cho các tia nhịp, tên bài, thanh tua và huy hiệu ứng dụng. Khi cùng bật vòng và phổ, mẫu 263 × 162 có bìa tăng từ 51,2 lên 57,6 pt, mẫu 350 × 345 từ 49,4 lên 75,7 pt. Kích thước thực còn phụ thuộc thiết lập và hình dạng ô.

## Dựng và kiểm tra

Cần iPhoneOS SDK, Clang, công cụ liên kết Mach-O, ldid và dpkg-deb. Các lần kiểm tra ở đây dùng SDK 16.5. Xem `Tests/verification-76.txt` để biết phạm vi, kết quả và giới hạn mô phỏng. Không kèm âm thanh gốc trong mã nguồn.

```sh
bash Tools/build.sh
bash Tests/run.sh --host-only
bash Tests/album_sanitize.sh
# GNU libobjc và Clang trên Linux. Có thể bỏ đối số WAV để dùng mẫu thử.
bash Tests/live76.sh
python3 Tests/route76.py
# So sánh thêm với bản 75 nếu có mã nguồn cũ đã giải nén.
python3 Tests/route76.py ../v75
# Tuỳ chọn, WAV mono PCM 16-bit 24 kHz, ít nhất 11,7 giây.
bash Tests/live76.sh input.wav
python3 Preview/Measured76/samples.py input.wav positions.txt
python3 Preview/Measured76/replay.py input.wav positions.txt demo.mp4
```

Mô phỏng dùng đối tượng MediaControls thay thế, đồng hồ kiểm thử và dữ liệu âm thanh đầu vào. Hình ảnh minh hoạ được vẽ lại. Chưa đo tốc độ khung hình, độ trễ, pin, nhiệt độ hoặc khả năng cung cấp mẫu của từng ứng dụng trên iPhone.

---

## Lịch sử bản 75

Các bước cài và chỉ dẫn nạp lại bên dưới dành riêng cho phiên bản cũ.

# ControllCenter Plus 1.2.6-75 · Music Plus · Rootless

Bản 75 nâng cấp từ 1.2.6-74. Gói `com.saoqiang.controllcenter` cho môi trường Rootless, firmware từ iOS 15.0, có mã arm64 và arm64e. Cần CCSupport, PreferenceLoader và môi trường hỗ trợ MobileSubstrate. Giữ nguyên mã gói, các khoá cài đặt và đường dẫn thư viện nền.

## Cài và kiểm tra nhanh

1. Cài đè DEB Rootless lên bản 74. Nên dùng **Reboot Userspace** một lần trong công cụ jailbreak để MediaRemoteUI nạp lại CCPMRemote. Không cần nhập lại ảnh hay video đã chọn.
2. Mở Cài đặt → ControllCenter Plus → Trung Tâm Điều Khiển Music Plus → Video Nền Music Plus. Bật **Tuỳ Chỉnh Nền**, chọn video và tắt **Ẩn Nền Khi Có Bài Hát** khi muốn thấy nền lúc đang nghe. Bật phổ trong **Phổ Âm Và Thanh Tua**.
3. Phát một bài có âm thanh rõ, vuốt mở, nhấn giữ để mở rộng, thu gọn và đóng. Lặp lại khi đang quay và thử bật, tắt ghi hình ngay khi đang mở. Nhạc phải tiếp tục đúng trạng thái. Thử bấm tạm dừng và phát một lần sau khi ô đứng yên. Chuyển bài, đổi loa và tai nghe rồi thử lại.
4. Nếu phổ đứng yên, giữ ô mở trong lúc nghe ít nhất 5 giây. Đóng bảng và xem **Tín hiệu gần nhất** trên trang Music Plus trong 5 phút. Cần phân biệt âm lượng bằng 0, kênh không phản hồi và thiếu dữ liệu. Mục này giúp kiểm tra nguồn phổ, không xác định ứng dụng nào đã ngắt phát.
5. Để so sánh nhiệt và pin, giữ cùng độ sáng, bài, nền, đầu ra, thời lượng, trạng thái pin và nhiệt ban đầu. So sánh riêng các lượt mở nhỏ, mở rộng, có quay và không quay. Nếu cần xác định lý do nhạc dừng trên máy, đối chiếu đúng thời điểm với nhật ký gián đoạn âm thanh của iOS và ứng dụng phát.

## Thay đổi có thể kiểm tra

- Đường nền Music Plus và xem trước riêng chỉ đọc luồng hình, không kích hoạt phiên âm thanh. Bản 74 đã có cơ chế này. Không thấy lệnh tạm dừng tự động trong luồng mở bảng. Bản 75 huỷ lần chạm đang dở khi chuyển kiểu hiển thị, đóng bảng hoặc rời cửa sổ. Nút chỉ nhận lần nhả tay hợp lệ, giữ khả năng kích hoạt qua trợ năng. Không tự phát lại bài đã tạm dừng.
- Trên các phiên bản iOS hỗ trợ, chỉ yêu cầu phân tích qua cặp phương thức chuyên biệt có thể hoàn tác. Bỏ phương thức kích hoạt chung trên iOS 17 trở lên. Sau khi mất dữ liệu, kiểm tra lại chủ sở hữu bộ phân tích, không ép bật lại đối tượng đã bị hệ thống dừng. Nếu iOS không cấp nguồn thật hoặc thiếu giao diện tương thích, phần theo nhạc sẽ lắng xuống. Khi có tín hiệu mới, hiệu ứng tiếp tục. Bộ trộn trong mediaserverd giữ nguyên từ 74.
- Tạm giữ bộ đọc nền và đăng ký âm thanh đang dùng trong tối đa khoảng 100 ms khi chuyển cửa sổ. Dừng nhịp vẽ ngay khi rời cửa sổ. Cập nhật tên bài trong khoảng chuyển không làm mất bộ đọc. Đóng thật, ẩn nền theo bài hát hoặc tắt tính năng vẫn có hiệu lực ngay. Ngừng đồng hồ tiến độ khi bảng bị ẩn và gộp các yêu cầu đọc đầu ra âm thanh.
- Lớp hiển thị bận chỉ giữ một hình chờ. Khoảng thử lại tăng từ 1/60 lên 1/30 rồi 1/15 giây. Giới hạn số lần thử, đặt lại mốc thời gian khi tiếp tục, không phát dồn. Nếu dịch vụ đa phương tiện khởi động lại, mở lại nguồn nền đang hiển thị.
- Khi kéo rộng, cột phổ dùng dữ liệu đo ở độ rộng hiện có. Chờ chiều rộng ổn định 90 ms khi tăng hoặc 150 ms khi giảm trước khi yêu cầu bộ trộn đổi số dải. Không đợi khoảng này để vẽ. Giữ cấu hình 48 dải khi dùng đồng thời hiệu ứng cột quanh bìa. Giữ đường bao, vệt sáng và độ hiện của phổ khi chuyển ngắn, đặt lại khi đổi bài. Dùng lại các lớp mặt nạ và bỏ tính đường viền tiến độ lúc tắt.
- Mục tiêu hiển thị hiệu ứng vẫn là 60 Hz khi dùng thường, 30 Hz khi quay hoặc bật Nguồn điện thấp, 20 Hz khi iOS báo nóng nghiêm trọng. Khi quá nóng hoặc bật Giảm chuyển động, chuyển nền sang ảnh tĩnh. Các mức này là cấu hình, không phải số FPS đo trên máy.

## Phạm vi kiểm thử

Xem `Tests/verification-75.txt`. Kiểm tra trên máy biên dịch bằng mã C và Objective-C, dữ liệu âm thanh trích từ đoạn quay được cung cấp, đồng hồ và dịch vụ iOS mô phỏng. Không kèm tệp âm thanh cá nhân. Chưa chạy trên SpringBoard của iPhone, chưa đo nhiệt, pin, độ trễ đầu cuối hoặc khung hình thực tế. Độ mượt còn phụ thuộc thiết bị, ứng dụng phát và nguồn âm mà iOS cho phép.

Các hướng dẫn cũ, tệp trong Preview/Measured74 và các nhật ký đến bản 74 bên dưới được giữ để đối chiếu lịch sử.

---

# ControllCenter Plus 1.2.6-74 · Music Plus · Rootless

Bản 74 sửa cách hiển thị nền video khi đang nghe nhạc và cách nhận tín hiệu cho hiệu ứng. Đóng gói cho Rootless, mã gói `com.saoqiang.controllcenter`, đích iOS 15.0 trở lên, arm64 và arm64e. Cần CCSupport, PreferenceLoader và môi trường hỗ trợ MobileSubstrate. Không cần cài thêm FlexMusic.

## Nâng cấp từ bản 73

1. Cài đè gói DEB Rootless. Giữ lại lựa chọn nền, GIF, các công tắc và thư viện cũ. Sau khi cài, nên dùng **Reboot Userspace** một lần trong công cụ jailbreak để nạp lại các thành phần âm thanh trong `mediaserverd` và `MediaRemoteUI`.
2. Mở Cài đặt → ControllCenter Plus → Trung Tâm Điều Khiển Music Plus. Trang **Video Nền Music Plus** vẫn ở vị trí thứ năm. Bật **Tuỳ Chỉnh Nền** rồi chọn **Chọn Hình Nền**. Dùng **Thêm** để nhập từ Ảnh. **Xem Trước** hiển thị video im lặng lặp lại, chạm video hoặc nút phải để dừng và tiếp tục. **Đổi Tên** và **Xoá** chỉ tác động bản sao của tweak.
3. Muốn vừa xem nền vừa nghe nhạc, tắt **Ẩn Nền Khi Có Bài Hát**. Khi bật, nền ẩn cả khi bài tạm dừng nhưng thông tin bài vẫn còn. Công tắc này không điều khiển phát nhạc.
4. Để kiểm tra phổ, mở **Phổ Âm Và Thanh Tua** và bật cột phổ. Phát bài có tiếng, mở ô Music Plus ít nhất 5 giây rồi đóng và xem **Tín hiệu gần nhất** ở trang Music Plus trong 5 phút. Mục này cho biết đã nhận được phổ, mức âm bằng 0, kênh không phản hồi hay bị ngắt.

## Đường xử lý đã sửa

| Thành phần | Hoạt động trong bản 74 |
| --- | --- |
| Nền và xem trước | `Common/CCPMFramePump.m` mở đúng một luồng hình bằng AVAssetReader, từ chối tệp có luồng âm. AVSampleBufferDisplayLayer nhận ảnh NV12. Không khởi chạy AVPlayer, không phát tiếng, không kích hoạt hay đổi loại phiên âm thanh. Không tự bấm phát lại sau khi iOS ngắt nhạc. |
| Hiển thị | `MusicPlus/CCPMBackgroundView.m` đọc ngoài luồng giao diện. Mỗi bộ đọc chỉ để chờ một khung hình. Giữ vị trí khi đổi độ phân giải, dừng bộ đọc cũ trước khi mở bộ mới. Nếu lớp hiển thị lỗi, thử giải phóng hàng đợi rồi tạo lại. Dùng ảnh chờ và giãn thời gian thử lại khi không mở được video. Khi bảng ẩn, dừng đọc và chỉ giữ ảnh chờ tối đa khoảng 15 giây. |
| Nguồn âm | iOS 15 và 16 ưu tiên phổ từ bộ trộn. Trên iOS 16, khi kênh này thiếu dữ liệu, có thể dùng tín hiệu thật do MediaRemoteUI cung cấp. iOS 17 trở lên dùng MediaRemoteUI nếu phiên bản hệ thống hỗ trợ. Không lấy tiếng từ micro. Các tiến trình trao đổi mức âm, độ rộng, dấu thời gian và trạng thái qua Darwin Notify. Không lưu âm thanh thô vào tệp. |
| Phục hồi | Khi thay đầu ra, đổi trạng thái quay hoặc dịch vụ đa phương tiện khởi động lại, bộ đọc kiểm tra lại đăng ký. Khi chưa có nguồn, tiếp tục dò thưa dần sau bốn lượt đầu. Không dò lại khi dữ liệu đang đến đều. Không ép bật lại bộ phân tích vừa bị hệ thống dừng. |
| Phổ, vòng, độ nảy và hạt theo nhạc | Ưu tiên nguồn đang có mẫu thực, loại dữ liệu của phiên trước và mẫu cũ quá 120 ms. Khi mất cả hai nguồn, mức vẽ hạ dần về trạng thái nghỉ. Hiệu ứng tiếp tục theo tín hiệu khi có dữ liệu mới. Không dựng nhịp từ BPM, thời gian chạy hoặc ảnh bìa. Các hiệu ứng trang trí độc lập như xoay bìa và GIF vẫn có thể chuyển động. |
| Thu gọn, mở rộng và quay màn hình | Không đọc tên đầu ra âm thanh đồng bộ trong lúc mở rộng. Dùng lại nhịp vẽ đang có để kiểm tra các lớp hiệu ứng. Giảm vùng vẽ lại của vệt sáng. Khi khung bị trễ, ưu tiên cột phổ và lớp trước, gộp việc vẽ trang trí phía sau. Không tạo thêm bộ hẹn giờ để giám sát. |

Tần số mục tiêu của hiệu ứng là 60 Hz khi dùng thường, 30 Hz khi quay hoặc bật Nguồn điện thấp và 20 Hz khi iOS báo nóng nghiêm trọng. Video đã nhập có giới hạn riêng tối đa 30 hình/giây. Khi quay hoặc tiết kiệm pin, ưu tiên bản nhẹ 768 × 432 nếu có. Khi máy nóng nghiêm trọng hoặc bật Giảm chuyển động, nền chuyển sang ảnh tĩnh. Giảm chuyển động cũng tạm dừng các hiệu ứng động. Tần số thực tế phụ thuộc thiết bị và tải hệ thống.

## Quan sát và kiểm chứng

Trong đoạn IMG_2368.MOV, nhạc vẫn nghe được và thời gian bài tăng, trong khi có lúc hàng cột phổ gần như nằm ngang. Bản ghi không xác định được tác nhân ngắt nhạc ở lần mở khác. Bản 73 dùng AVQueuePlayer cho nền đã tắt tiếng. Bản 74 loại bỏ đường phát đó trong Music Plus và phần xem trước riêng của nó. Các mục video khác trong Cài đặt giữ cách xem trước cũ.

Kết quả dưới đây là mô phỏng Linux sử dụng mã C của dự án. Giao diện, lịch gọi, AudioUnit và Darwin Notify được giả lập. Không có thiết bị iOS trong môi trường dựng.

| Phép thử | 1.2.6-73 | 1.2.6-74 |
| --- | ---: | ---: |
| Gói nhận được khi phát lặp âm thanh hai giờ theo đồng hồ mô hình | 310.118 / 310.230 | 310.230 / 310.230 |
| Lần bỏ qua cửa sổ âm đầu khi chuyển sang quay trong phép thử trên | 112 | 0 |
| Nhận lại ngay khi cấp lại dữ liệu sau gián đoạn mô phỏng | 153 / 153 | 153 / 153 |
| Lần dùng mẫu đã quá 120 ms trong phép thử trên | 837 | 0 |
| Lần ra quyết định theo BPM thử nghiệm khi không còn dữ liệu | 8.426 | 0 |
| Lần đọc đầu có gói mới khi hai đồng hồ chạy độc lập | 1.479 / 1.536 | 1.536 / 1.536 |
| Tuổi mẫu lớn nhất trong các gói mới của phép thử hai đồng hồ | 46 ms | 34 ms |
| Tuổi trung bình của các gói mới, tính gần đúng từ từng nhóm | 10,95 ms | 11,13 ms |

Trong bài hai giờ, âm thanh thực từ bản ghi được lặp, có 239 lần chuyển trạng thái quay, 1.028 lần thay đổi độ rộng và 153 khoảng cố ý ngừng cấp dữ liệu. BPM 126 chỉ dùng làm đầu vào thử để phát hiện nhịp thay thế. Trong bài hai đồng hồ, dùng tín hiệu thử với 8 cỡ khối, 96 độ lệch lịch gọi và hai tốc độ 44,1 và 48 kHz. Thời điểm kiểm tra đầu sau chuyển sang quay đổi từ khoảng 33,3 ms xuống 24 ms. Tuổi gói mới bình quân tăng nhẹ, số lần có gói mới ngay lượt đầu và tuổi lớn nhất cải thiện. Không đồng nhất tuổi gói với độ trễ nghe nhìn, FPS hoặc thời gian chạm.

Ba bài mô hình riêng biệt kiểm tra mỗi bài một tỷ bước. Không phải một tỷ lượt phát video hoặc thử máy thật. Xem các thông số chi tiết và SHA-256 trong `Tests/verification-74.txt`.

## Dựng lại và chạy kiểm tra

Dùng `bash Tools/linux-build.sh --rootless-only` để chuẩn bị công cụ hoặc `bash Tools/build.sh` nếu đã có clang, SDK iPhoneOS 16.5, ld64, llvm-lipo và ldid. Tệp ZIP không kèm SDK, nhạc, bản ghi màn hình hay dữ liệu cá nhân trên máy.

```bash
bash Tests/run.sh packages/*.deb
bash Tests/stress74.sh
OMP_NUM_THREADS=4 bash Tests/stream70.sh
gcc -std=c11 -O3 -Wall -Wextra -Werror -fopenmp Tests/AlbumBillion.c -lm -o /tmp/album74
OMP_NUM_THREADS=4 /tmp/album74 1000000000
python3 -B Tests/callback74.py ../source73
python3 -B Tests/audio_input70.py input.wav ../source73
python3 -B Tests/endurance74.py input.wav ../source73
python3 -B Tests/endurance74.py input.wav
python3 -B Preview/Measured74/samples.py input.wav levels.txt
python3 -B Preview/Measured74/replay.py input.wav levels.txt demo.mp4
```

Đổi `../source73` thành thư mục bản 73. Khi chỉ kiểm tra bản mới có thể bỏ đối số này. Dùng WAV mono PCM 16 bit 24 kHz có nhạc cho bài âm thanh. Phim minh hoạ dùng 351 cửa sổ đầu tương đương 11,7 giây ở 30 hình/giây, cần Pillow, NumPy và FFmpeg. Phần thân trình phát, bìa và nền trong phim là minh hoạ. Cột phổ và vòng được tính từ âm thanh. Các bài vòng đời Objective-C cần clang, GNU libobjc và phần đầu thư viện tương ứng trên Linux.

## Kiểm tra trực tiếp trên máy

- Phát cùng một bài, mở và đóng bảng nhanh khi nền tắt, khi dùng ảnh, rồi khi dùng video. Thử cả video có tiếng trong Album. Mục tiêu là bài hát vẫn chạy qua đúng đầu ra, nền không phát tiếng và lệnh tạm dừng thủ công vẫn có hiệu lực.
- Bắt đầu quay trước và sau khi mở bảng. Nhấn giữ để mở rộng, thu gọn nhiều lần, tua, chuyển bài, thử loa máy và tai nghe. Kiểm tra phổ khi có tiếng và đoạn im lặng. Khi không có dữ liệu, xem dòng chẩn đoán trước khi mở lại bảng.
- Nếu muốn xác nhận độ mượt và mức tiêu thụ, đo trên cùng thiết bị, độ sáng và nhiệt độ ban đầu, cùng bài và cùng nền, với và không quay. So sánh thời gian khung hình, CPU, nhiệt độ và năng lượng. Chưa có số đo phần cứng hay kết quả chạy SpringBoard, PhotosUI, MediaRemoteUI và AVFoundation trực tiếp.

---

# Lịch sử các phiên bản

Các mục dưới đây ghi lại cách hoạt động của từng bản cũ. Phần hướng dẫn bản 74 ở đầu tài liệu được ưu tiên khi có khác biệt.

# ControllCenter Plus 1.2.6-73 · Video Nền Music Plus · Rootless

Bản nâng cấp từ 1.2.6-72 dành cho iOS 15 trở lên với CCSupport và PreferenceLoader. Giữ nguyên mã gói `com.saoqiang.controllcenter`. Bốn mục Music Plus có trước vẫn ở vị trí cũ. FlexMusic R6 là bản đối chiếu về hành vi, không phải thư viện bắt buộc.

## Sử dụng

1. Cài đè gói Rootless, respring một lần và mở lại Cài đặt. Bật công tắc chính của ControllCenter Plus. Nếu chưa có ô **MusicPlus**, thêm ô của CCSupport vào Trung tâm điều khiển.
2. Vào **Trung Tâm Điều Khiển Music Plus → Video Nền Music Plus**. Đây là mục thứ 5, với dòng mô tả **Chọn Ảnh Hoặc Video**.
3. Bật **Tuỳ Chỉnh Nền**, mở **Chọn Hình Nền**, nhấn **Thêm** ở góc phải và chọn ảnh hoặc video từ Album. Có thể chọn nhiều tệp. Khi nhập xong, tệp đầu tiên nhập thành công sẽ được chọn. Chạm ảnh thu nhỏ để đổi nền.
4. Ba nút dưới cùng tác động lên tệp có dấu chọn. **Xem Trước** mở ảnh hoặc trình phát video của iOS. **Đổi Tên** chỉ đổi tên hiển thị. **Xoá** yêu cầu xác nhận, xoá bản sao và bỏ chọn. Tệp gốc trong Album được giữ nguyên.
5. **Ẩn Nền Khi Có Bài Hát** luôn nằm ngoài danh sách con. Khi bật, nền ẩn cả lúc đang phát lẫn tạm dừng nếu vẫn còn thông tin bài. Nền hiện lại khi không còn tiêu đề, nghệ sĩ, album, ảnh bìa, trạng thái đang phát và thời lượng lớn hơn 0,1 giây. Tắt Tuỳ Chỉnh Nền để trở lại nền mặc định mà vẫn giữ lựa chọn.

Tệp thử đi kèm `Ho-Chieu-MusicPlus-Loop-12s.mp4` là một video riêng. Lưu vào Ảnh và dùng nút Thêm để nhập nếu muốn thử. Video không được cài sẵn vào DEB. Có thể dựng lại bằng `python3 Preview/Background73/loop.py lake.mp4`.

Hai công tắc mặc định tắt. Không cần bật công tắc tổng của mục Video Trung Tâm Điều Khiển. Khi đổi lựa chọn, Preferences ghi cấu hình và gửi thông báo Darwin. MusicPlus đọc lại cấu hình. Không cần respring sau mỗi lần đổi nền.

## Hành vi và tài nguyên

| Tình huống | Cách xử lý |
| --- | --- |
| Ảnh | Tạo ảnh đã xoay theo hướng tệp, cạnh dài tối đa 2048 px. Giải mã nền ngoài luồng chính, cạnh dài tối đa 1536 px. |
| Video | Khi nhập, Preferences chỉ xuất track hình. Mục tiêu tối đa 1280 × 720 theo chiều video, tối đa 30 khung/giây. Hình lấp đầy khung, giữ tỉ lệ nên có thể cắt mép. |
| Quay màn hình, phản chiếu hoặc Nguồn điện thấp | Dùng bản nhẹ đã tạo khi nhập nếu có, tối đa 768 × 432 theo chiều video. Không tạo thêm tệp nếu bản chính đã đủ nhỏ. Khi đổi bản, tạm dừng video cũ, giữ khung trong lúc chuyển và tua theo vị trí hiện tại. |
| Máy nóng mức nghiêm trọng hoặc bật Giảm chuyển động | Dùng ảnh tĩnh. Nếu không mở được video, thử bản còn lại hoặc giữ ảnh tĩnh. Thiếu ảnh nền hợp lệ thì giữ giao diện hệ thống. |
| Đóng bảng hoặc ẩn nền | Tạm dừng ngay. Giữ hàng đợi đã dừng tối đa khoảng 1,5 giây để mở lại nhanh và giải phóng ảnh sau khoảng 15 giây nếu vẫn ẩn. Không thêm đồng hồ quét từng khung hình. |
| Thu gọn và mở rộng | Nền nằm dưới bìa, GIF, chữ, thanh tua và nút nhạc. Khi đang có bài và nhấn giữ, nền phủ phần thân và chừa nút điều khiển loa và TV. |

Thư viện dùng `/var/mobile/Library/Application Support/ControllCenter Plus/MusicPlus/Backgrounds/<UUID>/`. Mỗi mục có `info.plist`, `thumb.jpg`, `poster.jpg`, có thể thêm `clip.mp4` và `light.mp4`. Video dài cần thời gian nhập và dung lượng cho bản sao. Ảnh đưa qua bộ chọn nền được dùng làm ảnh tĩnh. Hiệu ứng GIF góc vẫn dùng mục GIF riêng.

## Kiểm chứng và dựng lại

- `bash Tools/linux-build.sh --rootless-only` dựng gói. Mã nguồn không kèm bộ SDK và bộ công cụ tạm.
- `bash Tests/run.sh --host-only` kiểm tra mô hình C, cấu hình và các kiểm thử hồi quy trên máy dựng. `bash Tests/background_lifecycle.sh` cần Clang, libobjc và tiêu đề GNU Objective-C.
- `python3 -B Tests/background73.py packages/*.deb` kiểm tra gói, tạo tệp mẫu bằng FFmpeg và mô phỏng thư viện. Có thể truyền thêm thư mục mã nguồn FlexMusic R6 ở cuối để kiểm tra biểu thức ẩn nền của bản đối chiếu.
- `python3 Preview/Background73/render.py demo.mp4` dựng phim minh hoạ bằng Pillow, NumPy, cc và FFmpeg. Hai bố cục MusicPlus lấy từ hàm C của dự án. Màn hình cài đặt, thao tác và FlexMusic trong phim được vẽ mô phỏng. Trình xem trước thực tế mở qua iOS.
- `Tests/verification-73.txt` ghi kết quả và SHA-256 của DEB. Kiểm tra trên Linux chưa chạy trực tiếp PhotosUI, AVFoundation, SpringBoard hoặc thiết bị iOS.

### Những điểm cần đo trên iPhone

Thử ảnh ngang, ảnh dọc và video có tiếng, đổi bài rồi tạm dừng, đóng mở nhanh, nhấn giữ và thu gọn. Lặp lại với ghi màn hình, Nguồn điện thấp và Giảm chuyển động. Kiểm tra nhạc vẫn phát, nền không phát tiếng, không che thao tác và không còn giải mã khi bảng đóng. So sánh thời gian xuất hiện khung đầu, số khung rớt, CPU và năng lượng với cùng video khi bật và tắt nền trên cùng thiết bị. Chưa có kết quả đo phần cứng cho bản này.

---

# ControllCenter Plus 1.2.6-72 · MusicPlus · Rootless

Dành cho máy dùng Dopamine, mục tiêu thử nghiệm iOS 16.0 và 16.5. Bản này nâng cấp từ 71. Mã gói và thiết lập cũ được giữ nguyên. Cài đè DEB Rootless, respring một lần và mở lại Cài đặt. Không cần cài FlexMusic hoặc DEB RootHide để mở trang mới.

## Thông Tin Và Lời Bài Hát

Bật công tắc chính của ControllCenter Plus. Mở **Trung Tâm Điều Khiển Music Plus → Thông Tin Và Lời Bài Hát** ở vị trí thứ tư. Bốn công tắc mới mặc định tắt. Không cần respring khi đổi thiết lập.

| Mục | Hoạt động |
| --- | --- |
| Hiện Lời Bài Hát | Dùng lời trong dữ liệu bài đang phát. Nếu thiếu, đọc dữ liệu phù hợp từ BL23LyricsBridge khi có. Khi chưa đến câu đầu, câu trống hoặc không có lời, dùng nghệ sĩ hoặc album. |
| Cuộn Chữ Khi Quá Dài | Chỉ dòng tràn khung mới cuộn. Dòng vừa khung đứng yên. Tắt để dùng dấu ba chấm. |
| Đổi Chỗ Tên Bài Và Lời | Chuyển dòng phụ lên trên. Khi không có lời, dòng phụ là nghệ sĩ hoặc album, giống FlexMusic R6. |
| Đổi Màu Chữ | Áp dụng cho cả hai dòng. Tắt để trở về chữ trắng. |
| Chuyển Màu | Chọn màu đầu dải và cuối dải. Bảng chọn có màu tùy chỉnh và độ đục. Giá trị ban đầu là `#FFFFDA` và `#C6A9DC`. |
| Theo Bìa | Lấy mẫu từ ảnh bìa hiện tại. Dùng thuật toán màu chữ của R6, nâng độ sáng nếu tông màu quá tối, dùng trắng nếu chưa có bìa. |

### Nguồn lời và giới hạn

- Dựa trên mã **FlexMusic 1.1.6~rebuild6 VI** được cung cấp. Trang mới có khóa riêng trong miền cấu hình MusicPlus. Không ghi vào cấu hình FlexMusic hoặc BL23LyricsBridge.
- Nhận chuỗi thường, chuỗi có định dạng hoặc dữ liệu UTF-8 và UTF-16 từ MediaRemote. Với dữ liệu LRC, chọn câu theo thời gian phát và vị trí đang kéo, hỗ trợ nhiều mốc trên một câu và độ lệch `[offset:...]`. Văn bản không có mốc được ghép thành một dòng như R6. MusicPlus không tự suy ra thời điểm từng câu.
- Nguồn dự phòng là miền `com.binglan.bl23lyricsbridge` và thông báo `com.binglan.bl23lyricsbridge/changed`. Đọc đồng thời TrackID, Lyrics, TS, Title và Artist. Nếu biết mã bài thì phải trùng mã. Khi mã cục bộ trống thì so cả tên bài và nghệ sĩ. Nếu TS dương, tuổi dữ liệu theo thời gian CF phải trong khoảng −2 đến 30 giây.
- Cả hai DEB FlexMusic được cung cấp đều là bên đọc dữ liệu lời. Bộ phát dữ liệu bridge riêng không đi kèm bản này. MusicPlus không gửi tên bài ra ngoài hoặc tải lời trên mạng. YouTube, Telegram và các ứng dụng khác có thể chỉ cung cấp tên bài hoặc nghệ sĩ.
- Để tránh cấp phát lớn, bộ đọc giới hạn 131.072 đơn vị UTF-16 và 8.192 mốc. Dòng hiển thị cuộn có bề rộng tối đa 4.096 pixel. Một bài rất dài chỉ có văn bản thường có thể bị cắt. Khi bật Giảm chuyển động, chữ đứng yên, dải màu giữ tĩnh và GIF chỉ hiện khung đầu.

## GIF nổi và biểu tượng Đổi GIF

**Bố Cục Trình Phát → GIF Trung Tâm Điều Khiển** giữ nguyên kích thước 1–300 pt, mặc định 50 pt. GIF nổi phía trên chữ và các thành phần trong ô, không thu ngắn dòng chữ, không tự giảm độ đậm. GIF không nhận thao tác chạm. Hãy dịch GIF hoặc giảm kích thước nếu muốn đọc phần chữ bị che. Phần vượt ra ngoài ô vẫn bị cắt.

Sau khi chọn GIF trong Album, chính GIF đó xuất hiện ở đầu dòng **Đổi GIF** thay hai mũi tên xanh. Khung xem trước lớn đã được loại bỏ từ bản 71. Chọn lại tệp gốc từ Album để nhận chất lượng mới nếu trước đó đã dùng bản 71. Bản cũ vẫn đọc được, nhưng không thể phục hồi chi tiết đã mất từ bộ nhớ đệm.

- Khi nhập, giữ tỷ lệ, nền trong suốt và không phóng vượt kích thước nguồn khi lưu. Giới hạn tối đa 900 pixel một cạnh, 120 khung và 24 MiB cho dữ liệu điểm ảnh bản lớn. Tệp dài sẽ có độ phân giải thấp hơn. Hạn mức áp dụng cho dữ liệu điểm ảnh, không phải toàn bộ RAM của hệ thống.
- Nếu ảnh lớn hơn 150 pixel, tạo thêm bản 150 pixel một lần trong Cài đặt. Ô ở kích thước tối đa 50 pt có thể dùng bản này. Tăng kích thước sẽ dùng bản lớn. Nếu thiếu hoặc hỏng bản nhỏ, tự đọc bản lớn. Cả hai bản lưu theo cùng một mã và cùng bị gỡ khi xóa GIF. Ảnh gốc trong Album không bị xóa.
- Core Animation đảm nhiệm chữ cuộn, chuyển màu và phát GIF. Lời có mốc dùng chung đồng hồ thanh tua. Khi đóng bảng, dừng hoạt ảnh, hủy tác vụ lời cũ và gỡ đăng ký thông báo bridge. GIF trong ô giới hạn trung bình 25 khung/giây, giảm xuống 12 khi quay màn hình hoặc tiết kiệm pin, 8 khi máy báo mức nhiệt nghiêm trọng.

## Đối chiếu và thử trên máy

Các phép thử trên máy build được lưu trong `Tests/verification-72.txt`. Chạy `bash Tests/run.sh packages/*.deb` khi có một DEB đã build. So sánh với bộ R6 riêng bằng `python3 -B Tests/info72.py THU_MUC_R6 ROOTLESS.deb ROOTHIDE.deb`. Các bài `Tests/lyrics_lifecycle.sh` và `Tests/corner_lifecycle.sh` dùng Linux, Clang, GNU libobjc và đối tượng mô phỏng. Xem `Tools/build.sh` cho công cụ build.

Trên máy thật, thử một bài có lời LRC và một bài chỉ có nghệ sĩ. Tua tới và lùi, đổi bài khi đang nhận lời, thử đảo dòng, chuyển màu và đổi bìa. Thử lại khi quay màn hình với bốn bố cục và chế độ mở rộng. Kiểm tra nút phát và thao tác tua ngay dưới GIF. Kết quả mô phỏng không đo được nhiệt độ, mức pin, CPU, bộ nhớ GPU hoặc độ trễ trên iPhone thật.

---

# ControllCenter Plus 1.2.6-71 · MusicPlus GIF · Rootless

Bản thử cho iOS 16.0 và 16.5 với Dopamine. Nâng từ bản 70, giữ nguyên mã gói và thiết lập cũ. Công tắc GIF mới mặc định tắt.

## Cách dùng

1. Cài đè gói DEB Rootless bằng trình quản lý gói, respring một lần rồi mở lại Cài đặt. Bật công tắc chính của ControllCenter Plus và thêm ô MusicPlus vào Trung tâm điều khiển nếu chưa có.
2. Mở **Trung Tâm Điều Khiển Music Plus → Bố Cục Trình Phát**. Bật **GIF Trung Tâm Điều Khiển** ngay dưới **Tùy chọn khác**. Trang này không có khung xem trước hay ảnh thu nhỏ.
3. Nhấn **Thêm GIF** để mở thư viện Ảnh trực tiếp. Bộ chọn của iOS cũng có thể hiện ảnh tĩnh. MusicPlus chỉ nhận GIF động có ít nhất hai khung. Chờ nhập xong và mở Trung tâm điều khiển. GIF xuất hiện ở góc trên bên phải ô MusicPlus, kể cả khi tạm dừng nhạc. Các lần thay đổi sau không cần respring.
4. **Kích thước** điều chỉnh cạnh khung vuông từ 1 đến 300 pt, mặc định 50 pt. GIF giữ đúng tỷ lệ. Chỉnh **Vị trí ngang** và **Vị trí dọc** bằng thanh kéo hoặc nút Trái, Phải, Lên, Xuống. Mỗi lần bấm dịch 1 pt. Đặt cả hai về 0 để trở lại vị trí ban đầu. Thanh kéo lưu khi thả tay.
5. **Đổi GIF** mở lại thư viện. Hủy hoặc chọn tệp không hợp lệ sẽ giữ ảnh trước đó. Tắt rồi bật lại vẫn dùng được GIF đã chọn. Nút thùng rác có bước xác nhận và chỉ xóa bản lưu riêng của MusicPlus. Ảnh gốc trong Album vẫn còn.

GIF nằm sau chữ và các nút, không nhận thao tác chạm. Khi kích thước lớn hơn ô, phần tràn bị cắt và có thể dịch ảnh để chọn vùng muốn giữ lại. Ảnh lớn hơn 65% cạnh ngắn của ô tự giảm độ đậm để dễ đọc. Phần mở rộng chừa chỗ cho nút chọn đầu ra âm thanh khi đủ rộng. Khi **Ẩn hết** đang ẩn ô chờ, GIF cũng nghỉ. Nếu bật **Giảm chuyển động** của iOS, GIF hiện khung tĩnh.

## Tải xử lý và giới hạn

- Quá trình nhập diễn ra ở nền trong Cài đặt. Đầu vào tối đa 64 MiB, 16 triệu điểm ảnh mỗi khung theo kích thước đầu ảnh và 2.000 khung. MusicPlus lưu tối đa 120 khung, cạnh tối đa 512 pixel và tổng dữ liệu điểm ảnh tối đa 8 MiB cho GIF mới. Mức này không bao gồm bộ nhớ của iOS, GPU và bộ giải mã. GIF dài có thể kém nét ở kích thước lớn.
- Core Animation phát lại các khung đã chuẩn bị. Tốc độ trung bình giới hạn ở 25 khung/giây, 12 khi ghi màn hình hoặc tiết kiệm pin, 8 khi iOS báo trạng thái nhiệt nghiêm trọng. GIF rất ngắn được kéo dài đủ hai khoảng khung. Không tạo vòng lặp giải mã hay bộ hẹn giờ vẽ riêng.
- Đóng Trung tâm điều khiển sẽ ngừng hoạt ảnh. Mở lại trong 6 giây có thể dùng lại dữ liệu đã nạp. Sau đó MusicPlus bỏ bộ nhớ đệm khi ô vẫn đóng. Cảnh báo thiếu bộ nhớ cũng giải phóng dữ liệu khi ô đang ẩn.
- Hai thư viện âm thanh CCPMMixer và CCPMRemote giữ nguyên từng byte so với gói 70. Các tệp GIF trang trí nằm riêng với ảnh nút điều khiển.

## Kiểm tra

Kết quả build, kiểm tra nâng cấp, mô phỏng, phân tích tĩnh và kiểm tra bộ nhớ nằm trong `Tests/verification-71.txt`. Chạy `bash Tests/run.sh packages/*.deb` sau khi build một gói. Bài thử tùy chọn `python3 -B Tests/corner71.py duong-dan.gif` dùng Pillow và bộ lập lịch C thật. `bash Tests/corner_lifecycle.sh` dùng Clang và GNU libobjc trên Linux để kiểm tra các phương thức vòng đời với đối tượng mô phỏng.

Chưa đo trên iPhone thật. Để đối chiếu, thử cùng bài nhạc ở cùng độ sáng với GIF tắt và bật, lần lượt khi ghi và không ghi màn hình. Thử chuyển cả bốn bố cục, nhấn giữ mở rộng, tua, tạm dừng, đổi GIF và mở lại sau hơn 6 giây. Đánh giá riêng mức tải, nhiệt độ và pin trên thiết bị. Có thể tắt công tắc mới để về cách hiển thị cũ.

---

# ControllCenter Plus 1.2.6-70 · MusicPlus · Rootless

Bản thử cho iOS 16.0 và 16.5 với Dopamine, nâng từ gói 1.2.6-69. Mã gói, tên mô-đun, thiết lập, bốn bố cục và cách mở rộng được giữ nguyên. Phần âm thanh dùng chung đường phát của hệ thống. Chưa xác nhận trên iPhone thật với YouTube, Telegram hoặc các ứng dụng khác.

## Cài và kiểm tra

1. Lưu công việc đang mở. Cài đè gói DEB Rootless bằng trình quản lý gói đang dùng. Chọn **Reboot Userspace** một lần trong Dopamine để nạp lại cả phần trộn âm thanh và giao diện. Không cần xóa thiết lập.
2. Mở Cài đặt → ControllCenter Plus → Trung Tâm Điều Khiển Music Plus. Bật phổ âm và vòng nhịp quanh bìa để đối chiếu hai hiệu ứng trong video. Chọn một đoạn có tiếng, phát qua loa máy. Nếu Giảm chuyển động đang bật, hiệu ứng động sẽ nghỉ theo thiết lập hệ thống.
3. Thử riêng YouTube và Telegram. Mở ô trong khi phát, ghi màn hình, đóng và mở lại ô, nhấn giữ mở rộng, tua, chuyển bài, tạm dừng rồi phát tiếp. Thử cả trường hợp đã quay trước khi mở ô. So sánh cùng bài, cùng âm lượng, cùng hiệu ứng và độ sáng với lúc không ghi. Lặp lại khi chuyển loa sang tai nghe và khi phát lâu hơn thời gian từng xảy ra lỗi.
4. Nếu cột đứng, đóng Trung tâm điều khiển sau ít nhất 5 giây đang phát. Vào lại trang chính MusicPlus trong 5 phút. Dòng **Tín hiệu gần nhất** nằm dưới ba mục chính. Ghi lại đúng nội dung dòng này, thời gian bài có chạy hay không, ứng dụng và đầu ra âm thanh. Không cần gửi lại bản ghi nếu đã có đủ thông tin.
5. Nếu cần quay về phiên bản trước, cài lại gói 1.2.6-69 rồi dùng Reboot Userspace. Hai phiên bản có cùng cấu trúc cài đặt.

## Quan sát và phạm vi sửa

- Trong 54 khung hình lấy mẫu từ 0,0 đến 5,3 giây của video, đỉnh của cả 25 cột hồng giữ cùng một hàng điểm ảnh. Thời gian bài vẫn tăng, bìa quay, hạt ở nút tua vẫn chuyển động và có nhạc. Clip bị cắt ở khu vực bên dưới, chưa thể đánh giá các nút GIF. Không có dữ liệu trực tiếp về bộ trộn hoặc thời gian CPU/GPU trên máy quay.
- Bản 69 có thể chọn kênh đầu tiên chứa một giá trị khác 0 dù đó chỉ là nhiễu rất nhỏ. Bản 70 so sánh phần tín hiệu thay đổi theo thời gian giữa các kênh và bỏ qua thành phần một chiều khi chọn kênh. Khi bộ trộn báo thay đổi định dạng đầu ra, mô-đun đọc lại thông số. Đã kiểm tra riêng trường hợp chuyển từ Float32 tách kênh sang Int16 xen kẽ.
- Luồng trộn chuyển tối đa một cửa sổ mono 512 mẫu vào bộ nhớ tạm của chính tiến trình. Tác vụ gửi định kỳ lấy cửa sổ gần nhất, xóa ô tạm rồi tính phổ. Không ghi mẫu âm ra đĩa, không mở mic và không chia sẻ âm thanh thô với tiến trình khác. Khung im lặng được giới hạn tần suất. Hai phần hiển thị dùng chung các giá trị năng lượng theo tần số.
- Trên iOS 16, khi bộ trộn bị gián đoạn, MusicPlus có thể nhận dạng sóng từ MediaRemoteUI. Mã kiểm tra chữ ký phương thức trước khi dùng. Chỉ yêu cầu phân tích trên bộ phân tích sẵn có khi đọc được trạng thái và có thể hoàn tác. Nếu sau 2 giây vẫn không nhận được khung, mô-đun trả lại thay đổi của nó. Nếu hệ thống không cấp tín hiệu cho cả hai nguồn, cột sẽ về mức nghỉ. BPM thực của bài chỉ hỗ trợ hiệu ứng nhịp.
- Bìa, vòng nhịp, hạt và phổ cập nhật theo nhịp hiển thị. Khi gần trễ hạn, chỉ mặt sau của kiểu Quỹ đạo có thể hoãn vẽ lại. Lớp hạt nút tua giới hạn tỉ lệ vẽ ở 2× khi chạy nhẹ. Mục tiêu vẫn là 60 Hz khi bình thường, 30 Hz khi quay hoặc tiết kiệm pin, 20 Hz khi nóng ở mức nghiêm trọng. Chưa đo được FPS, nhiệt độ, độ trễ chạm hay mức tiêu thụ pin trên thiết bị.

## Kiểm chứng

Đoạn âm thanh lấy từ clip dài 5,31 giây. Đầu vào thử là bản mono 24 kHz. Các kịch bản kênh trái có nhiễu và đổi định dạng là điều kiện được thêm vào khi thử. Không thể suy ra cấu hình kênh thật của iPhone từ bản ghi. Không đóng gói video hay âm thanh của người dùng.

| Tình huống mô phỏng với nhạc từ clip | Bản 69 có phổ khác 0 | Bản 70 có phổ khác 0 |
| --- | ---: | ---: |
| Đầu vào sạch, 30 Hz | 159/159 | 159/159 |
| Kênh trái có nhiễu rất nhỏ, 30 Hz | 0/159 | 159/159 |
| Đổi định dạng giữa phiên, 30 Hz | 80/159 | 159/159 |
| Đầu vào sạch, 60 Hz | 318/318 | 318/318 |
| Kênh trái có nhiễu rất nhỏ, 60 Hz | 0/318 | 318/318 |
| Đổi định dạng giữa phiên, 60 Hz | 160/318 | 318/318 |

Bộ thử theo phiên chạy 1.000.000 phiên × 1.000 bước quyết định, gồm 500 triệu bước có cờ ghi hình và 500 triệu bước bình thường. Bộ kiểm tra quyết định độc lập của phiên bản cũ cũng được chạy lại. Đây là thử logic có đếm và mã đối chiếu. Phép tính FFT và chuyển dữ liệu qua tiến trình được kiểm tra riêng trên mô hình Linux.

Chi tiết và SHA-256 trong `Tests/verification-70.txt`. Các lệnh kiểm tra từ thư mục gốc với GCC, Python 3 và công cụ dựng tương ứng được liệt kê dưới đây.

```bash
bash Tests/stream70.sh 1000000
bash Tests/album_billion.sh 1000000000
bash Tests/run.sh --host-only
bash Tests/album_sanitize.sh
python3 -B Tests/replay70.py
python3 -B Tests/cadence70.py
python3 -B Tests/render_cost70.py
```

Để đối chiếu với bản 69 đã giải nén, chạy `python3 -B Tests/replay70.py --baseline ../v69` và `python3 -B Tests/dsp_compare70.py ../v69`. Tệp `Tests/audio_input70.py` nhận WAV mono PCM 16-bit 24 kHz từ bên ngoài. Dựng gói với `bash Tools/linux-build.sh --rootless-only` hoặc `bash Tools/build.sh` nếu đã có SDK và bộ công cụ. Phần bên dưới lưu lịch sử các bản cũ.

---

# ControllCenter Plus 1.2.6-69 · MusicMotion · Rootless

Bản thử nghiệm từ SRC 1.2.6-68, dành cho lỗi mất hiệu ứng sau một thời gian phát và giật khi chuyển trạng thái quay màn hình. Mục tiêu thử là iOS 16.0 và 16.5 với Dopamine. Toàn bộ trang cài đặt và định danh MusicPlus giữ nguyên.

## Điểm đã xác định trong bản 68

- Ô nhạc có thể tự kết thúc phiên sau khi kiểm tra thấy giao diện đã rời màn hình. Nếu iOS chỉ gắn lại view mà bỏ qua thông báo mở ô, các bộ đếm và hiệu ứng đã dừng có thể không được khởi động lại.
- CCPMTransport ghi nhớ GIF đang chạy. Nếu hệ thống xóa hoạt ảnh mà giữ ảnh và trạng thái trong bộ nhớ, việc đặt cùng ảnh một lần nữa có thể bị bỏ qua.
- Bộ nhận đã có cơ chế đăng ký lại. Nếu lỗi nằm ở mã đăng ký của bên gửi, đăng ký lại bên nhận không đủ. Đã tái hiện riêng trường hợp này với kênh mô phỏng.
- Tốc độ mục tiêu khi ghi hình ở bản 68 đã là 30 Hz. Vòng bìa, các kiểu trang trí, phổ và hạt vẫn có thể dồn việc vào một khung sắp trễ. Chưa có bản ghi hiệu năng trên máy người dùng để kết luận chính xác nguyên nhân giật.

## Thay đổi trong bản 69

- Theo dõi lần gắn lại cửa sổ và trạng thái trình bày của Trung tâm điều khiển. Kiểm tra có giới hạn, vô hiệu hóa lần thử cũ khi đóng và không tự mở giao diện. Dùng lại bộ kiểm tra trạng thái phát mỗi 1,5 giây để kiểm tra đồng hồ vẽ, GIF và lớp chuyển màu khi ô hiện. Khi phát mà đồng hồ vẽ mất nhịp trên 0,8 giây, lần kiểm tra tiếp theo có thể tạo lại đồng hồ.
- Khi ghi màn hình, giữ đường dữ liệu và thanh tua chạy. Nếu còn dưới 3 ms trước hạn vẽ, có thể hoãn cập nhật trang trí trong khoảng thời gian giới hạn. Giảm số lần dựng lại đường vẽ khi mức thay đổi rất nhỏ. Khi bắt đầu hoặc dừng quay, xác nhận lại báo tạm dừng thoáng qua trong cửa sổ 350 ms. Lệnh bấm nút phát và dừng trực tiếp vẫn được ưu tiên.
- Sửa kênh gửi khi lỗi ghi lặp lại, kể cả trường hợp vòng vẫn có dữ liệu nhưng kênh thanh bị hỏng. Đăng ký kênh mới trước khi nhả kênh cũ. Nếu vẫn thất bại, tăng dần khoảng chờ đến 16 giây. Không thực hiện đăng ký lại trong callback trộn âm thanh.
- Dùng đường MediaRemote chung cho ứng dụng phát nhạc. Khi thiếu phản hồi trạng thái phát, thử tốc độ phát có dấu thời gian mới thuộc cùng yêu cầu. Không tạo BPM, thời lượng, phổ âm hoặc quyền tua giả. Ứng dụng không cung cấp dữ liệu Now Playing, luồng trực tiếp, tin thoại và các đường phát bên ngoài có thể thiếu một số chức năng.

## Cách thử trên thiết bị

1. Lưu công việc, cài đè DEB Rootless bản 69. Dùng **Reboot Userspace** một lần trong Dopamine để cả tiến trình âm thanh và giao diện nạp bản mới. Không cần xóa cài đặt hay gỡ chủ đề.
2. Phát một bài có thông tin trong trình phát hệ thống. Thử riêng YouTube và Telegram. Kiểm tra bìa quay, GIF, thời gian, phổ và khả năng thao tác khi không ghi hình. Tắt Giảm chuyển động trong lúc đối chiếu nếu muốn thấy đủ hoạt ảnh.
3. Dùng cùng bài, cùng mức sáng và hiệu ứng, thử bật và tắt ghi màn hình khi đang nghe. Mở, đóng và nhấn giữ ô vài lần, chuyển bài, tạm dừng rồi phát tiếp. Thử lâu hơn khoảng thời gian từng xuất hiện lỗi.
4. Nếu còn lỗi, quan sát xem thời gian ở trình phát hệ thống có tiếp tục chạy không và GIF có đứng cùng lúc với phổ không. Không cần dòng trạng thái tín hiệu để thử.

## Kiểm chứng

Xem Tests/verification-69.txt để đối chiếu mã băm và kết quả. Dựng bằng Tools/linux-build.sh với tùy chọn --rootless-only hoặc Tools/build.sh khi môi trường đã có sẵn SDK. Các phần dưới là tài liệu lịch sử từ bản 68 trở về trước.

---

# ControllCenter Plus 1.2.6-68 · Music Plus · Rootless

Bản 68 đóng gói lại tính năng của bản 67 đã duyệt. Số phiên bản của gói, mô-đun và phần cài đặt được tăng để trình quản lý gói nhận diện bản nâng cấp. Gói giữ tên `com.saoqiang.controllcenter`, khoá cài đặt và các phụ thuộc cũ. Video là mô phỏng trên máy dựng. Chưa đo FPS, nhiệt độ, lượng pin tiêu thụ hoặc độ trễ chạm trên iPhone.

## Dùng cấu hình trong video

1. Với thiết bị Rootless dùng `/var/jb`, nâng cấp bằng DEB. Có thể nâng cấp trực tiếp từ bản 65, 66 hoặc 67. Gói không tự dừng tiến trình. Sau khi cài, nạp lại giao diện (Respring) nếu trình quản lý gói chưa thực hiện. Nếu nâng cấp từ bản 65 hoặc 66 và phổ chưa phản hồi, hãy lưu công việc rồi dùng **Reboot Userspace** trong công cụ jailbreak để nạp lại tiến trình âm thanh.
2. Bật **Trung Tâm Điều Khiển** trong ControllCenter Plus. Chọn ô **Music Plus** cỡ **3×2**. Dùng tỉ lệ bìa 0,8, các độ lệch bằng 0, chữ 13 pt và chiều dài thanh tua 1,0.
3. Trong **Hiệu Ứng Bìa Album**, bật **Vòng Nhịp Quanh Bìa Album** ở cường độ 1,0. Chọn **Dải Màu**, đầu trắng `#FFFFFF`, cuối xanh nhạt `#DDF6F3`. Bật **Hạt Theo Nhịp**, đặt **Số Hạt** bằng 20. Chọn **Chỉ hiện hạt** để có vòng giống cảnh đầu. Đặt màu hạt trắng hoặc trắng pha xanh. Tắt vòng tiến độ, phóng to và xoay nếu muốn đối chiếu đúng cấu hình này.
4. Trong **Phổ Âm Và Thanh Tua**, bật phổ màu trắng, bật **Đổi Màu Thanh Tua** và chọn **Chuyển Màu** từ `#FFFFFF` đến `#B9F2F5`. Bật **Hiện Nút Kéo** màu trắng cỡ 12 pt và **Hạt Ở Nút Kéo** màu trắng. Bấm **Xong** sau khi chọn màu. Các giá trị đã lưu trước đó vẫn được ưu tiên.
5. Từ trang bìa, chọn **Kiểu Thanh Nhạc** để đổi giữa sáu kiểu. Danh sách dùng tên 22 pt theo cỡ chữ hệ thống và dấu chọn. Thẻ nhạc mẫu, hình thu nhỏ và mô tả riêng của từng kiểu đã được gỡ. Bảng 50 màu và bộ chọn màu của iOS vẫn có sẵn.

## Bố cục, tín hiệu và hiệu năng

- Trong ô ngang, bố cục dành vùng tròn cho bìa rồi tính trần từng cột ở gần vòng. Khi bật kiểu thanh nhạc cùng vòng, phần trang trí ngoài bìa co theo chỗ trống. Với ô 263 × 162 pt và cấu hình trên, đường kính bìa tăng từ 33,43 lên 51,20 pt. Ở mức tín hiệu 1,0, đường kính tính đến đầu tia là 70 pt. Kích thước thực còn phụ thuộc ô, vị trí, vòng tiến độ, độ mạnh và mức phóng to.
- Hạt bắt đầu ngoài tia, tỏa ra và mờ dần ở rìa vùng chữ, cột phổ và khung trình phát. Tổng số hạt quanh bìa vẫn theo lựa chọn 0–50. Khi phối hợp hai hiệu ứng, chúng chia nhau giới hạn này. Nút kéo dùng vùng hạt riêng, tăng mật độ khi kéo.
- Music Plus dùng một CADisplayLink cho bìa, cột phổ và hạt. Mục tiêu là 60 Hz khi bình thường, 30 Hz khi iOS báo đang thu hoặc phản chiếu màn hình hay bật tiết kiệm pin, 20 Hz khi trạng thái nhiệt ở mức nghiêm trọng trở lên. Phần xử lý âm thanh nhận yêu cầu tiết kiệm riêng. Chế độ nhẹ giảm bóng mờ và giới hạn độ phân giải lớp vẽ kiểu thanh. Chuyển động có bù thời gian và có giới hạn khi giao diện bị ngắt lâu.
- Trình đọc vẫn chạy trên hàng đợi riêng. Khi phiên còn hoạt động và không có khung hợp lệ trong ít nhất 1,2 giây, lần yêu cầu kế tiếp sẽ đăng ký lại kênh. Nếu tiếp tục mất dữ liệu, các lần thử sau cách nhau ít nhất 2, 4, 8 rồi 16 giây. Khung im lặng hợp lệ cũng đặt lại thời gian chờ. Nguồn nhạc không cấp được dữ liệu phổ thì cột trở về mức nghỉ. Hệ thống không tự tạo phổ giả.
- Mất tín hiệu có thể do nguồn phát, đường âm thanh hoặc trạng thái tiến trình. Kiểm tra **Tín hiệu gần nhất** sau khi đóng Trung tâm điều khiển. Khi tạm dừng, đóng ô hoặc bật **Giảm chuyển động**, hiệu ứng động sẽ nghỉ. Lệnh tua phụ thuộc quyền của ứng dụng phát.

## Kiểm tra trước khi dùng lâu

Thử liên tiếp hai bài có bìa khác nhau, mở rộng và thu nhỏ, đóng rồi mở lại Trung tâm điều khiển. Kéo qua cả hai đầu với nút 5, 12 và 25 pt. So sánh khi quay và khi tắt quay ở cùng mức sáng và cùng bài nhạc, rồi thử bật tiết kiệm pin. Nếu hiệu ứng dừng trong lúc âm thanh vẫn phát, ghi lại phiên bản iOS, ứng dụng nhạc, trạng thái tín hiệu, hiệu ứng bật cùng lúc và thời điểm lỗi để khoanh vùng.

## Dựng lại và xác minh

- Từ thư mục gốc, dùng `bash Tools/linux-build.sh --rootless-only` hoặc `bash Tools/build.sh` nếu đã có SDK và công cụ biên dịch. Bản 68 dùng Clang 22, iPhoneOS SDK 16.5, đích iOS 15 trở lên, hai kiến trúc arm64 và arm64e trong DEB `iphoneos-arm64`.
- `bash Tests/run.sh --host-only` chạy các kiểm tra cục bộ. `bash Tests/run.sh packages/*.deb` kiểm tra cả DEB khi thư mục chỉ có một gói. `bash Tests/album_sanitize.sh` và `bash Tests/sanitize.sh` dùng ASan và UBSan cho phần C. `Tests/motion67.c` kiểm tra bố cục và hai giờ mô phỏng. `bash Tests/album_ipc64.sh` dùng kênh giả lập và kiểm tra mất đăng ký.
- `bash Tests/album_billion.sh 1000000000` chạy một tỷ trường hợp logic với hạt giống cố định, chia đều theo cờ quay. Phạm vi gồm chọn nguồn, trạng thái hoạt động, khung im lặng, nhịp cập nhật, lịch thử lại, bước lọc và ngân sách hạt. Mỗi trường hợp là một tập đầu vào số. Phép thử này không chạy UIKit, không kết xuất một tỷ khung hình và không đo điện năng.
- `Preview/Motion67` có mã dựng video dọc 56 giây. Dùng Python với NumPy và SciPy, Node.js với `@napi-rs/canvas`, phông Inter, trình biên dịch C và FFmpeg. Chạy `bash film.sh` rồi `python3 media.py` ngay trong thư mục đó. Đoạn minh hoạ dùng nhạc tự tổng hợp, hình bìa vẽ bằng mã, phép phân tích phổ, bố cục và chuyển động từ các tệp tiêu đề trong dự án. Giao diện UIKit, thao tác điều khiển và gián đoạn dữ liệu được mô phỏng. Các khung cận cảnh, lưới so sánh và chú thích chỉ có trong video.
- Kết quả của lần dựng này nằm ở `Tests/verification-68.txt`. Tệp `Tests/verification-67.txt` lưu kết quả kiểm tra bản 67 và video đã duyệt. Phần dưới lưu thông tin các bản trước. Hướng dẫn trên áp dụng cho bản 68.

---

# ControllCenter Plus 1.2.6-65 · MusicPlus · Rootless

## Thử thanh nhạc trên iOS 16

1. Cài DEB trên jailbreak **Rootless** dùng `/var/jb`. Gói này dành cho `iphoneos-arm64` và chứa mã arm64, arm64e. Nếu vừa nâng cấp, lưu công việc rồi dùng **Reboot Userspace** trong ứng dụng jailbreak một lần để giao diện và bộ trộn âm thanh cùng nạp bản mới.
2. Bật công tắc tổng và dùng ô **Music Plus** trong Trung tâm điều khiển. Mở **Cài đặt → ControllCenter Plus → Trung Tâm Điều Khiển Music Plus → Hiệu Ứng Bìa Album → Hạt Theo Nhịp**.
3. Bật **Hạt Theo Nhịp**, đặt **Số Hạt** lớn hơn 0 và chạm **Kiểu Thanh Nhạc**. Chọn một hàng có hình minh họa. **Chỉ hiện hạt** là mặc định để giữ giao diện cũ khi nâng cấp. Những lần đổi kiểu sau đó áp dụng trực tiếp.
4. Để đối chiếu video, thử ô 3×2, vị trí và kích thước mặc định, 32 hạt, độ đục 1,00. Thử riêng từng kiểu trước khi bật thêm vòng nhịp, xoay bìa hoặc phóng to.

| Lựa chọn | Cách nhận biết |
|---|---|
| Sóng chân bìa | 35 thanh chạy theo đường cong phía dưới bìa. |
| Sóng đôi | Hai cụm đối xứng, mỗi bên 16 thanh. |
| Vòm LED | 45 cột sáng, mỗi cột 7 nấc trên một vòm tròn. |
| Hạt nhạc | 14 cụm, mỗi cụm có 5 thanh nhỏ chuyển động quanh bìa. |
| Quỹ đạo | Thanh nhạc đi theo vành elip nghiêng, nửa sau bị bìa che khuất. |

Các kiểu mới dùng bìa tròn, tự thu theo khoảng trống và có bảng màu thanh riêng như trong demo. Màu theo bìa hoặc dải màu, số lượng và độ đục áp dụng cho hạt bay. Số hạt là giới hạn số hạt bay đồng thời, độc lập với số thanh của mỗi kiểu. Mức 0 tắt cả hạt lẫn thanh.

Khi kiểm tra, phát nhạc có tiếng, tắt **Giảm chuyển động** và mở ô Music Plus. Thử tạm dừng, phát tiếp, đổi bài, đổi kiểu, mở rộng và thu gọn. Nếu không thấy chuyển động, xem **Tín hiệu gần nhất** ở cuối nhóm Hạt Theo Nhịp. Bản 65 dùng chung nguồn tín hiệu của bản 64. Khi chỉ có BPM, nhịp được ước tính theo vị trí bài hát và không có phổ tần riêng của bài.

## Mã và kết quả thử

- Bộ trộn xuất 48 dải tần cho thanh, 72 dải cho vòng và mức âm RMS có dấu thời gian trong kênh hiện có. Nếu thiếu RMS thì dùng mức phổ hiện có. Không bật micro và không lưu âm thanh của người dùng.
- `Common/MusicBars.h` xử lý phổ và hình học. `Common/MusicBarDrawing.h` dùng chung cho ô nhạc và hình minh họa ở Cài đặt. Các lớp vẽ dùng chung đồng hồ hiển thị của bìa, dừng khi rời ô hoặc tạm dừng phát.
- Dựng bằng `bash Tools/linux-build.sh --rootless-only`. Chạy `bash Tests/run.sh --host-only` và `bash Tests/album_sanitize.sh` để kiểm tra logic và bộ nhớ. Dùng `python3 -B Tests/bar_compare.py` với NumPy, SciPy và trình biên dịch C để tái tạo nhạc demo và đối chiếu 2.160 khung tín hiệu.
- `Tests/verification-65.txt` chứa kết quả thử trên Linux và SHA-256 của DEB. Đối chiếu tín hiệu đo 48 dải, âm trầm và mức âm, không so sánh từng điểm ảnh. Chưa kiểm tra việc nạp thư viện, tốc độ vẽ hoặc pin trên iPhone thật.

---

# ControllCenter Plus 1.2.6-64 · MusicPlus · Rootless

Bản thử cho hai lỗi ở vòng nhịp và hạt trên ảnh bìa. Gói dùng tiền tố `/var/jb`, kiến trúc Debian `iphoneos-arm64`, có mã arm64 và arm64e. Máy dùng RootHide cần gói riêng.

## Kiểm tra trên iPhone

1. Cài nâng cấp trên môi trường Rootless. Lưu công việc đang làm, rồi dùng **Reboot Userspace** trong ứng dụng jailbreak một lần để các tiến trình âm thanh và giao diện cùng nạp bản mới. Gói không tự dừng dịch vụ nào. Các lần đổi công tắc sau đó áp dụng trực tiếp.
2. Bật **Trung Tâm Điều Khiển** trên trang chính và dùng ô **MusicPlus** của tweak. Trong **Trung Tâm Điều Khiển Music Plus → Hiệu Ứng Bìa Album**, bật riêng **Vòng Nhịp Quanh Bìa Album**. Phát một đoạn có tiếng rõ qua loa và mở ô trong 5–10 giây. Kiểm tra vòng khi thu gọn và khi mở rộng.
3. Tắt vòng, bật riêng **Hạt Theo Nhịp**, chọn 20 hạt và độ đục 1,00 để dễ quan sát. Sau đó bật cả hai. Thử tạm dừng, phát tiếp, tua, đổi bài, đổi màu, đóng rồi mở lại ô và thử với Bluetooth. Số hạt là giới hạn cùng lúc. Mức 0 tắt hạt. Khi bật Giảm chuyển động, vòng đứng yên và hạt không chạy.
4. Trong 5 phút, trở lại cuối nhóm **Hạt Theo Nhịp** và xem **Tín hiệu gần nhất**. Nếu chưa chạy, ghi lại dòng này kèm tên ứng dụng phát và loa hoặc Bluetooth. Chỉ cần ảnh dòng báo trạng thái, không cần gửi âm thanh hay thông tin cá nhân.

## Thay đổi kỹ thuật

- CCPMMixer nhận đầu ra từ các bộ trộn đa kênh, ma trận và không gian. Bổ sung thông báo sau khi trộn cho đường âm thanh không đi qua hàm AudioUnitRender. Hai đường dùng chung giới hạn tốc độ, bộ phân tích FFT và bộ đệm. Đường thông báo mới đọc định dạng ở lúc khởi tạo, tránh truy vấn ngược vào bộ trộn khi đang xử lý.
- Kiểm tra kích thước, định dạng và số kênh. Bổ sung PCM số nguyên có dấu 16 bit, 32 bit và 8.24 dạng packed. Chọn kênh có năng lượng cao với dữ liệu xen kẽ. Không mở micro, không ghi mẫu âm thanh ra đĩa. Chỉ truyền mức phổ và thông tin điều phối, chẩn đoán.
- Trên iOS 16, nếu thiếu phổ từ bộ trộn, MusicPlus có thể đọc thêm dạng sóng mà MediaRemoteUI đang cung cấp nếu có. Khi bộ trộn ổn định trở lại, ngừng yêu cầu nguồn phụ. iOS 15 tiếp tục dùng bộ trộn, iOS 17 trở lên dùng MediaRemoteUI.
- Nếu cả hai nguồn thiếu dữ liệu đủ lâu và bài hát có BPM hợp lệ, dùng BPM cùng vị trí phát để ước tính nhịp. Cài đặt ghi rõ khi dùng chế độ này. Nhịp ước tính có thể lệch phách thật. Không tự gán BPM mặc định. Nếu không có nguồn nào, vòng ở trạng thái nghỉ và hạt ngừng sinh. Khung âm thanh xác nhận im lặng không kích hoạt nhịp BPM.
- Bổ sung phản hồi cho dải trầm và cao bị bỏ sót. Hạt đầu tiên xuất hiện theo tín hiệu đo được, không chờ một lần chọn ngẫu nhiên. Điểm xuất phát tính từ mép bìa kể cả khi tắt vòng, dùng bìa vuông, bo góc hoặc có viền tiến độ.
- Giữ nguyên miền cài đặt, 24 dòng tùy chỉnh bìa, bộ lọc tiến trình và mã gói. Bản dựng Linux dùng thông tin phiên bản tương thích của CydiaSubstrate giống gói Rootless FlexMusic tham chiếu.

## Dựng và kiểm tra

| Mục | Lệnh từ thư mục mã nguồn |
|---|---|
| Dựng Rootless trên Linux x86_64 | `bash Tools/linux-build.sh --rootless-only` |
| Kiểm tra logic trên máy dựng | `bash Tests/run.sh --host-only` |
| Kiểm tra bộ nhớ và hành vi không xác định | `bash Tests/album_sanitize.sh` |
| Mô hình 3 tiến trình Linux và thông báo theo tên | `bash Tests/album_ipc64.sh` |
| Đối chiếu với nguồn 63 đã giải nén | `python3 -B Tests/AlbumRoute.py --compare63 /duong/dan/nguon63` |
| 1 tỷ trường hợp chọn nguồn và phát hạt, dùng GCC và OpenMP | `bash Tests/album_billion.sh` |

Xem kết quả, mã kiểm tra SHA-256 của DEB và giới hạn thử nghiệm trong `Tests/verification-64.txt`. Một tỷ trường hợp là các tổ hợp đầu vào cho logic chọn nguồn, độ mới, im lặng, BPM và số hạt. Phân tích âm thanh, dựng dữ liệu vòng và kiểm tra gói có bộ thử riêng. Chưa chạy trên iPhone thật. Linux mô phỏng AudioUnit, Darwin Notify và dữ liệu điều khiển hiển thị. Các bài thử không xác nhận việc nạp thư viện trong jailbreak cụ thể, độ trễ giao diện, nhiệt độ hoặc pin trên máy.

---

## Tài liệu các bản trước

# ControllCenter Plus 1.2.6-63 · Rootless · Hiệu ứng bìa album

Bản thử Rootless dùng kiến trúc gói iphoneos-arm64 và đường dẫn /var/jb. Trong gói có cả mã arm64 và arm64e. Nếu dùng môi trường RootHide, hãy chọn đúng bản dành riêng cho RootHide.

Lần kiểm tra sau video đã chuyển vùng chạm và VoiceOver sang khung bìa cố định. Khi đọc ảnh mặt nạ thất bại, MusicPlus thử lại ở lần mở tiếp theo. Nếu đổi A → B → A trong khi tải, kết quả từ lần chọn cũ sẽ bị bỏ qua. Vòng nhịp lấy tỉ lệ hiện tại ngay lúc đổi bố cục. Mức 0 hạt tắt phần xử lý hạt.

Dựng riêng Rootless trên Linux bằng `bash Tools/linux-build.sh --rootless-only`. Xem nhật ký của bản thử trong `Tests/verification-63.txt`.

Bản này phát triển từ 1.2.6-62. Trong Cài đặt, bật Trung Tâm Điều Khiển ở trang chính và chọn **Trung Tâm Điều Khiển Music Plus → Hiệu Ứng Bìa Album** ở hàng thứ hai. Các nhóm hiệu ứng hoạt động độc lập với công tắc Đổi Bố Cục Music Plus. Trình phát, điều khiển âm lượng, chủ đề và giao diện chờ tiếp tục dùng MusicPlus. Không cần cài FlexMusic.

## Điều khiển

| Nhóm | Thao tác |
|---|---|
| Vòng Tròn Tiến Độ | Bật, chọn màu bất kỳ, chỉnh 0,05–10,00 pt theo bước 0,05. Vòng theo vị trí phát, kể cả khi tua. Luồng trực tiếp không có thời lượng sẽ không có phần đã phát. |
| Ảnh Bìa Theo Nhịp Nhạc | Chọn Theo Bìa hoặc Dải Màu có hai đầu màu. Cường độ nhịp và mức phóng to từ 0,30× đến 2,50×. Độ đục từ 0,05 đến 1,00. Phóng to có công tắc riêng. |
| Hạt Theo Nhịp | Hai kiểu màu như vòng nhịp. Số hạt 0–50 là giới hạn hạt đang sống. Nhạc quyết định thời điểm phát hạt. Độ đục 0,05–1,00. |
| Mặt Nạ Ảnh Bìa | Mẫu sẵn gồm đĩa giữa và bốn vòng mờ. Tuỳ Chỉnh dùng một ảnh từ Photos. PNG trong suốt dùng kênh alpha, ảnh đục dùng độ sáng. Chạm lại để đổi hoặc xoá. Khi thiếu tệp, dùng mẫu sẵn. |
| Kiểu Hiển Thị Bìa Album | Xoay 0,20–5,00×, mặc định một vòng trong 18 giây ở 1×. Bán kính 0–30 pt, tối đa nửa cạnh bìa. Bật xoay hoặc vòng nhịp giữ bìa tròn như R6. Tắt cả hai để xem bo góc. |

Giá trị độ dày được quy đổi theo kích thước bìa chuẩn 64 pt. Nút −/+ chỉnh từng bước. Thanh trượt lưu khi thả tay. Theo mặc định giữ kiểu bo góc của bản 62 tới lần chỉnh đầu. Khi bật Giảm chuyển động, chuyển động theo nhịp và xoay tạm dừng. Không tạo tín hiệu nhạc giả khi nguồn âm thanh không phản hồi.

## Tích hợp và kiểm tra

- Nguồn tham chiếu do người dùng cung cấp là FlexMusic 1.1.6 rebuild6. Đã chuyển riêng phần bìa, tô màu, phổ và bộ đọc tín hiệu. Giữ logic kích thước và xử lý phát của MusicPlus. Không đăng ký thêm ô Control Center.
- CCPMMixer dùng bộ trộn hệ thống trong mediaserverd trên iOS 15–16. CCPMRemote dùng MediaRemoteUI từ iOS 17. Cả hai có bộ lọc riêng và kiểm tra phiên bản. Chỉ truyền dữ liệu mức âm đã phân tích qua Darwin Notify trong miền com.saoqiang.controllcenter.album. Khả năng nhận tín hiệu phụ thuộc thiết bị, nguồn phát, loại bộ trộn và việc nạp thư viện vào tiến trình tương ứng. Sau lần cài đầu, chỉ respring có thể chưa nạp được thư viện mới vào tiến trình âm thanh đang chạy.
- Cấu hình nằm trong miền cũ, khóa mới bắt đầu bằng ccbMusic. Mặt nạ nằm ở /var/mobile/Library/Application Support/ControllCenter Plus/MusicPlus/Masks. Không dùng dữ liệu cấu hình của FlexMusic.
- Lệnh dựng trên Linux x86_64 là `bash Tools/linux-build.sh`. Môi trường đã có SDK và công cụ có thể chạy `bash Tools/build.sh` và `bash Tools/build.sh --roothide`. Kiểm tra các gói bằng `bash Tests/run.sh`. Chạy mô hình với ASan và UBSan bằng `bash Tests/album_sanitize.sh`.
- Tái tạo mô phỏng từ thư mục Preview/Album63 bằng Python 3 với NumPy, SciPy, Pillow, trình biên dịch C, FFmpeg và font Inter. Chạy `python3 sound.py`, sau đó `python3 demo.py`. Để so sánh dùng `python3 compare.py /duong/dan/FlexMusic-R6-VI`. Video minh hoạ có phần bìa phóng lớn với giao diện dựng lại. Bảng chọn màu trên máy dùng UIColorPickerViewController của iOS.
- Chưa xác nhận trên iPhone. Cần thử nhận nhịp khi phát nhạc qua loa, Bluetooth và khi quay màn hình, chỉnh màu, nhập PNG, tua, đổi bài, tạm dừng, thu phóng, đóng/mở bảng và theo dõi nhiệt, pin. Nếu chỉ có vòng tiến độ và xoay hoạt động, kiểm tra trước việc nạp thư viện âm thanh và đường đi của tín hiệu. Không suy ra hiệu năng máy thật từ tốc độ dựng video trên Linux.

---

# ControllCenter Plus 1.2.6-62 · MusicPlus

Gói Rootless dành cho iOS 15 trở lên, dùng CCSupport và PreferenceLoader. Cài nâng cấp từ 58, 59, 60 hoặc 61 rồi respring. Bật công tắc tổng của ControllCenter Plus. Nếu ô chưa có trong Trung tâm điều khiển, thêm MusicPlus trong Cài đặt → TT điều khiển.

## Màn hình chờ bản 62

Khi chưa có bài, vòng ngoài và nốt nhạc thay nhau sáng lên trong chu kỳ 2,8 giây. Tám chữ **saoqiang** nhún lần lượt từ trái sang phải, cách nhau 0,13 giây. Cụm biểu tượng và chữ tự điều chỉnh theo khoảng trống phía trên hàng nút. MusicPlus dùng các đường vẽ vector và thông số chuyển động trong mã nguồn tham chiếu bạn cung cấp. Ô chạy độc lập và không cần cài FlexMusic.

Để thử, tắt **Ẩn biểu tượng khi chờ** và kết thúc phát cho đến khi thông tin bài cũ biến mất. Quan sát ít nhất hai chu kỳ, nhấn giữ để mở rộng rồi thu gọn. Chạm vào nốt nhạc để mở trình phát. Thử phát một bài có tiêu đề rồi tạm dừng, tên bài vẫn phải hiển thị. Bật **Giảm chuyển động** trong cài đặt Trợ năng để kiểm tra phiên bản tĩnh.

## Tùy chọn khác

Mở **Trung Tâm Điều Khiển Music Plus → Bố Cục Trình Phát → Tùy chọn khác** ngay dưới **Vị Trí Các Thành Phần**.

- **Ẩn biểu tượng khi chờ** mặc định tắt. Khi không có bài, ô hiển thị **saoqiang** cùng cụm điều khiển. Chạm vào vòng tròn có nốt nhạc để mở trình phát.
- Bật công tắc rồi chọn **Ẩn hết** để chỉ hiện nền. Chạm hai lần vào vùng trống để hiện lại biểu tượng và các nút. Chạm hai lần nữa để ẩn. Khi đóng bảng hoặc bắt đầu một bài, thao tác hiện tạm sẽ kết thúc.
- **Giữ nút** ẩn biểu tượng cùng chữ **saoqiang** và hiển thị ba nút. Khi tạm dừng mà ứng dụng còn cung cấp thông tin bài hát, MusicPlus vẫn hiển thị bài đó.
- **Tùy chỉnh ảnh nút phát → Ảnh cho từng nút** cho phép chọn trực tiếp từ Ảnh trên iPhone. Chạm Bài trước, Phát, Tạm dừng hoặc Bài sau. Ảnh hợp lệ được lưu ngay. Chạm lại để chọn ảnh khác hoặc khôi phục mặc định riêng cho nút đó.
- Nút dùng ảnh cá nhân trước, sau đó đến chủ đề Không Cần Mount rồi biểu tượng hệ thống. Tắt công tắc ảnh để tạm dùng chủ đề. Bật lại để lấy các ảnh đã lưu. Có thể kết hợp ảnh tĩnh và GIF ở cả bốn cỡ ô cũng như khi mở rộng.

## Hiệu năng và lưu trữ

Bộ chọn nhận ảnh từ album qua PhotosUI. ImageIO thu nhỏ từng khung theo tỉ lệ gốc, giữ độ trong suốt và ghi bản dùng cho nút. Dữ liệu của mỗi ảnh tối đa khoảng 2,9 MB với kích thước cạnh tối đa 120 pixel. Giới hạn đầu vào là 64 MB, 150 triệu điểm ảnh cho ảnh tĩnh, 16 triệu điểm ảnh mỗi khung GIF và 2.000 khung GIF. GIF dài được lấy mẫu tới 120 khung, cộng thời gian của các khung bỏ qua. Độ trễ dưới 11 ms được quy về 100 ms, trên 60 giây được giới hạn ở 60 giây.

Nếu bật Giảm chuyển động, phần xem trước và nút dùng khung đầu của GIF. Khi ô ẩn hoặc bảng đóng, hiệu ứng GIF dừng. MusicPlus giữ bản giải mã trong thời gian ngắn để mở lại nhanh, sau đó giải phóng khi bảng đã đóng 30 giây hoặc khi nhận cảnh báo bộ nhớ lúc ẩn.

Bản 61 dùng định danh riêng cho từng ảnh trong cài đặt. Thông báo Darwin yêu cầu mô-đun đọc cấu hình mới. Yêu cầu tải cũ chỉ được áp dụng khi định danh vẫn khớp. Nếu ảnh chưa có trên máy, iCloud cần tải ảnh về trước.

## Kiểm thử trên thiết bị

1. Chọn Ẩn hết khi đã kết thúc phát và ứng dụng đã xóa thông tin bài. Kiểm tra hai lần chạm, đóng và mở lại, đổi sang Giữ nút và thử nhấn giữ mở rộng.
2. Chọn một GIF cho Phát và ảnh tĩnh cho Tạm dừng. Thử phát, dừng, chuyển bài và kiểm tra ảnh sau khi mở lại Cài đặt.
3. Đổi Bài trước và Bài sau, hủy chọn giữa chừng, thử khôi phục một nút rồi bật tắt chủ đề. Kiểm tra cả 2×3, 4×2, 3×2 và 2×2.
4. Thử khi bật Giảm chuyển động, xoay máy và sau respring. Xem kết quả trên máy build trong `Tests/verification-62.txt`.

---

# ControllCenter Plus 1.2.6-60 · MusicPlus

Gói Rootless cho iOS 15 trở lên. Cần CCSupport, PreferenceLoader và môi trường hỗ trợ MobileSubstrate. Bản này giữ mã gói `com.saoqiang.controllcenter`, định danh ô và các khóa cài đặt của bản 59. Có thể nâng cấp trực tiếp từ 58 hoặc 59 rồi respring.

## Nhấn giữ để mở rộng

Bốn ô 2×3, 4×2, 3×2 và 2×2 mở cùng một bố cục theo kiểu trình phát iOS 16. MusicPlus tự vẽ giao diện và tiếp tục dùng cơ chế điều khiển phát nhạc hiện có. Khi thu lại, ô đọc 11 thông số vị trí và kích thước đã lưu. Bản này không thay mô-đun nhạc của Apple hay FlexMusic.

- Bìa và biểu tượng nguồn phát nằm cạnh tên thiết bị, tên bài và nghệ sĩ. Chạm bìa để mở ứng dụng phát nhạc nếu xác định được ứng dụng.
- Thanh tua dùng hai mốc thời gian phía dưới. Lệnh tua chỉ gửi khi thả tay trên bài cho phép tua. Hủy thao tác hoặc chuyển trạng thái giữa chừng sẽ bỏ giá trị kéo dở.
- Thanh âm lượng dùng `MPVolumeView` của iOS và chỉ gắn vào bảng khi mở rộng. Đầu ra có âm lượng cố định có thể không cho kéo thanh này.
- Nút AirPlay và nút **Điều khiển loa & TV khác** dùng `AVRoutePickerView` của iOS. Nút dưới ưu tiên thiết bị video. Đây là bộ chọn đầu ra, không phải bảng điều khiển phiên nhạc độc lập của HomePod hay Apple TV. Danh sách phụ thuộc vào thiết bị và kết nối.
- Hiệu ứng viền của ô dùng cơ chế hiện có. Viền tạm ẩn khi mở rộng và hiện lại khi thu gọn nếu đã bật. Không thêm lớp viền thứ hai vào bảng phát nhạc.

## Kết hợp chủ đề

Bật công tắc chung rồi vào **Trung Tâm Điều Khiển Không Cần Mount**. Chọn chủ đề, bật **Biểu tượng chủ đề** nếu dùng PNG và **Hiệu ứng chủ đề** nếu dùng gói động. Cả hai kích thước nút nhạc đều đọc chung chủ đề. Mỗi nút ưu tiên PNG, sau đó đến gói động tương thích, cuối cùng là biểu tượng hệ thống. Họa tiết chỉ xuất hiện nếu chủ đề có tài nguyên tương ứng.

Thư mục chủ đề chính ở `/var/jb/Library/Application Support/ControllCenter Plus/<tên chủ đề>/`. Vẫn đọc thư mục cũ `CCPlus`. Không cài thêm chủ đề và không chép đè thư mục người dùng.

| Nút | Tệp trong diy | Tên tương thích |
| --- | --- | --- |
| Bài trước | MusicPlus.previous.png | 上一曲.png, backward.fill.png |
| Phát | MusicPlus.play.png | 播放.png, play.fill.png |
| Tạm dừng | MusicPlus.pause.png | 暂停.png, pause.fill.png |
| Bài sau | MusicPlus.next.png | 下一曲.png, forward.fill.png |

Chấp nhận hậu tố `@2x`, `@3x` và PNG thường. Gói động hỗ trợ tên `PlayPauseStop.ca` và `ForwardBackward.ca`, có tệp `main.caml`. Có thể đặt trong `Bundle/MusicPlus.bundle/` hoặc `Bundle/MediaControls.framework/` của chủ đề. Việc nạp gói động phụ thuộc lớp riêng của iOS. Nếu thay tài nguyên khi đang mở Cài đặt, có thể nhấn làm mới chủ đề.

## Thử nhanh sau khi cài

1. Sau khi respring, vào **Cài đặt → TT điều khiển** và thêm **MusicPlus** nếu chưa có. Bật công tắc chung của ControllCenter Plus.
2. Bật **Trung Tâm Điều Khiển Music Plus → Bố Cục Trình Phát → Đổi Bố Cục Music Plus**. Chọn một cỡ, thay thử vị trí của bìa, mở Trung tâm điều khiển và nhấn giữ vào vùng trống của ô nhạc.
3. Khi đang phát một bài, thử tạm dừng, tiếp tục, chuyển bài, tua, chỉnh âm lượng và mở hai nút chọn thiết bị. Thu lại để đối chiếu vị trí đã lưu. Lặp lại với ba cỡ còn lại.
4. Thử bật, tắt chủ đề và viền. Kiểm tra khi xoay máy, khi đóng nhanh giữa lúc mở và khi không có bài nào đang phát.

Xem `Tests/verification-60.txt` để biết những gì đã kiểm tra trên máy build. Chưa chạy trên iPhone thật.

## Mã nguồn bản 60

- `Common/MusicExpanded.h` tính khung hiển thị và theo dõi lượt chuyển trạng thái. `MusicPlus/MusicPlus.m` quản lý vòng đời ô.
- `MusicPlus/CCPMOutputs.m` quản lý âm lượng, bộ chọn đầu ra và biểu tượng ứng dụng. `MusicPlus/CCPMTransport.m` vẽ ba nút và cập nhật trạng thái phát.
- `Runtime/Themes.m` cung cấp tài nguyên riêng cho MusicPlus qua `Common/MusicTheme.h`. Khi không có lớp cung cấp chủ đề, ô dùng biểu tượng hệ thống. Giao tiếp với phần Cài đặt giữ nguyên thông báo Darwin.
- Chạy `bash Tests/run.sh --host-only` và `bash Tests/sanitize.sh` trên Linux. Thiết lập SDK và công cụ theo đầu tệp `Tools/build.sh`, sau đó chạy `bash Tools/build.sh` để tạo gói Rootless trong `packages/`.

---

## Lịch sử bản 1.2.6-59 · MusicPlus

Bản Rootless để thử trên máy, dùng cùng mã gói với ControllCenter Plus 1.2.6-58. Gói dành cho iOS 15 trở lên trong môi trường jailbreak Rootless có hỗ trợ CCSupport và PreferenceLoader. Dùng trình quản lý gói để nâng cấp. Thực hiện respring sau khi cài.

## Thay đổi sau bản demo

- Thả tay để xác nhận tua. Khi hủy thao tác, cả thanh và hai mốc thời gian về đúng vị trí phát, kể cả khi đang tạm dừng.
- Bỏ qua sự kiện đóng trễ nếu người dùng đã mở lại TT điều khiển. Dừng cập nhật giao diện khi bảng đã ẩn.
- Dùng bộ đếm thông báo để kiểm tra thay đổi trước khi tính kích thước. Hạn chế đọc lại tệp cấu hình ở mỗi lần vuốt mở.
- Giữ cách xếp bìa trên chữ của ô 2×3 khi màn hình rộng. Kiểm tra thêm khung nhỏ từ 104 pt.

## Bố Cục Trình Phát

Trong Cài đặt → TT điều khiển, thêm **MusicPlus** và kéo ô đến vị trí mong muốn. Mô-đun này dùng CCSupport, có định danh `com.saoqiang.controllcenter.musicplus` và không yêu cầu cài FlexMusic. Nếu đã cài FlexMusic, có thể bỏ ô cũ khỏi danh sách điều khiển được bao gồm để chỉ hiện MusicPlus. Bản này không chỉnh thứ tự ô của người dùng.

Bật công tắc chung của ControllCenter Plus. Vào **Trung Tâm Điều Khiển Music Plus → Bố Cục Trình Phát**.

- **Đổi Bố Cục Music Plus** mở bốn lựa chọn theo thứ tự số cột × số hàng, gồm 2×3, 4×2, 3×2 và 2×2. Khi tắt, ô về cỡ 3×2 và giữ lựa chọn cho lần bật tiếp theo.
- **Bố Cục Bên Trong → Vị Trí Các Thành Phần** có 11 thanh chỉnh, mỗi thanh kèm nút − và +. Có thể chỉnh phần này cả khi dùng cỡ 3×2 mặc định. Kéo để xem giá trị và thả để lưu.
- Ô hẹp có thể đặt hai mốc thời gian xuống dưới thanh tua. Phần hiển thị giới hạn độ dịch chuyển và kích thước theo khung có sẵn. Giá trị đã lưu được giữ lại khi chuyển sang ô rộng hơn.

## Tổ chức mã nguồn

- `MusicPlus/` chứa mô-đun độc lập. Mã xử lý thông tin bài hát, lệnh điều khiển phát nhạc và cập nhật thời gian được điều chỉnh từ SRC FlexMusic R6 do người dùng cung cấp. Trình bày, định danh và cấu hình của MusicPlus được tách riêng.
- `Common/MusicGeometry.h` tính khung, `Common/MusicSettings.h` đọc cấu hình. Các khóa `ccbMusic…` thuộc miền thiết lập ControllCenter Plus. Khi thay đổi thiết lập, thông báo Darwin yêu cầu đọc lại giá trị. Các thay đổi bên trong ô chỉ cần tính lại vị trí. Thay đổi kích thước ô dùng luồng bố trí của `Runtime/Layout.m`.
- `Prefs/Resources/Settings.json` mô tả các trang. `Prefs/MusicRange.m` và `Prefs/MusicGesture.h` xử lý thanh chỉnh, bước giá trị và lưu khi kết thúc kéo.

## Kiểm tra trước khi cài

Chạy `bash Tests/run.sh --host-only` để kiểm tra logic và `bash Tests/sanitize.sh` để chạy bộ kiểm tra bộ nhớ. Trong môi trường đã cấu hình SDK iOS và công cụ liên kết theo `Tools/build.sh`, lệnh tạo gói là `bash Tools/build.sh` cho Rootless hoặc `bash Tools/build.sh --roothide` cho RootHide.

Bộ thử gồm 754.032 trường hợp bố cục và 1.574.272 phép kiểm tra logic phát nhạc. Gói Rootless chứa cả arm64 và arm64e. Chưa thử trên iPhone. Khi kiểm tra thiết bị cần xác nhận đăng ký ô trong CCSupport, chuyển kích thước khi mở lại bảng, đổi hướng màn hình, phát hoặc tạm dừng, chuyển bài, tua, hiển thị bìa và khôi phục cấu hình sau khi mở lại Cài đặt.

---

## Lịch sử bản 1.2.6-58

## Viền sáng khi vuốt mở Trung tâm điều khiển

Cài một trong hai gói Rootless hoặc RootHide phù hợp với môi trường jailbreak rồi respring. Khi nâng cấp từ bản 57, giữ nguyên lựa chọn kiểu viền, độ dày, bố cục và nền. Có thể cài lại bản 57 cùng loại nếu cần.

Trong video IMG_2335.MOV, ở lần mở đầu tiên các nút đã rõ tại giây 1,00. Viền vẫn chưa thấy ở giây 2,11, bắt đầu xuất hiện khoảng giây 2,14 và đã rõ ở giây 2,18. Mốc này mô tả lần mở trong video. Không thể biết chính xác thời điểm iOS gọi từng phương thức nếu chỉ nhìn bản ghi màn hình.

Mã bản 57 có hai điều kiện có thể kéo dài thời gian chờ. Lúc mở, mức sáng khởi đầu có thể giữ ở 0 cho tới khi nhận thông báo đã hiện bảng. Đồng thời, giới hạn độ sáng của lớp phủ dùng chung đường cong với thao tác đóng, giữ ở 0 đến 58% tiến độ và bỏ qua một số giá trị cuối gửi riêng lẻ. Vì hai điều kiện cùng tác động, các nút có thể đã hiện trong lúc viền vẫn tối.

### Cách bản 58 xử lý

- Khi iOS gửi tín hiệu kéo mở, viền được phép sáng ngay từ lần dịch chuyển xuống đầu tiên. Lớp viền nằm bên trong nút hoặc vùng chứa chuyển động của nút, vì thế vẫn đi theo độ hiện và vị trí của chính nút. Có thể giữ ngón tay giữa chừng mà không cần chờ thả tay.
- Khi chưa gắn viền, tận dụng lần bố trí đầu của hệ thống sau khi bảng có cửa sổ. Lần cập nhật đã xếp hàng sẽ bỏ qua phần việc vừa hoàn thành. Nếu không có lượt bố trí phù hợp, vẫn còn đường cập nhật cũ.
- Khi kéo ngược, hủy, mở rộng ô, chuyển ứng dụng hoặc đóng bảng, vẫn kiểm tra trạng thái trước khi cho sáng. Viền không thể tự hiện lại do một lệnh kết thúc đã cũ. Các lần đóng đã xác nhận dùng quy tắc của bản 57.
- Kiểm tra tên phương thức, số đối số, kiểu trả về và kiểu tọa độ trước khi dùng tín hiệu kéo. Khi iOS chỉ có một phần phương thức, tận dụng tín hiệu có sẵn. Nếu chỉ có tiến độ lớp phủ, giữ tối phần đầu chưa xác định và đạt độ sáng đầy đủ tại 35% tiến độ mở. Nếu chỉ có thông báo của UIKit, thời điểm hiện phụ thuộc vào iOS.
- Dùng lại bảy kiểu viền và năm mức độ dày. Không thêm bộ nhận chạm, bộ định giờ hay vòng lặp riêng theo từng khung hình. Giữ cơ chế điều chỉnh khi ghi hình, tạm dừng chuyển động trang trí khi iOS cảnh báo nhiệt độ nghiêm trọng và dọn bộ đệm khi có cảnh báo bộ nhớ.

### Kiểm tra

Các kịch bản, phạm vi và lệnh chạy nằm trong Tests/verification-58.txt. Video so sánh gồm vuốt mở, giữ tay rồi đổi hướng, đóng trong trạng thái ghi hình mô phỏng. Hai bản chạy cùng chuỗi lệnh. Dữ liệu độ sáng đích được lấy từ mã quản lý viền. Nút, hình nền, cú kéo, thời điểm thông báo và độ mờ của lớp cha được dựng minh họa. Không chứa ảnh hay âm thanh của video cá nhân.

Bộ thử dùng đối tượng thay thế cho UIKit và Core Animation. Chưa chạy bản 58 trên iPhone. Kết quả không đo được FPS, mức tiêu thụ pin, nhiệt độ hoặc RAM trên thiết bị. Khi đối chiếu trên cùng máy, nên thử cả mở lần đầu sau respring, kéo nhanh, kéo rồi giữ tay, hủy giữa chừng và mở lại ngay. Kiểm tra với cả hai trạng thái ghi hình và quan sát cả nhóm kết nối, thanh trượt, ô 1×1 và ô lớn.

## Lịch sử từ 1.2.6-57

# ControllCenter Plus 1.2.6-57

## Cài đặt

Chỉ cài một gói phù hợp với môi trường jailbreak rồi respring. Rootless dùng gói iphoneos-arm64. RootHide dùng gói iphoneos-arm64e. Cả hai đều có mã cho arm64 và arm64e. Bản 57 giữ mã gói, bộ cài đặt và bảy kiểu vòng sáng của bản 56. Có thể quay về bản 56 cùng loại nếu cần.

## Vòng sáng khi kéo Trung tâm điều khiển

Trong video IMG_2331.MOV, các nút đã mất nhưng vòng sáng của bảy ô 1×1 vẫn còn trên nền màn hình chính. Khi mở lại cũng có lúc viền xuất hiện trước nút. Bài thử tái hiện tình huống lớp chứa ô vẫn sáng trong lúc nội dung đã ẩn, còn thông báo đóng đến muộn nửa giây. Đây là một cách tái hiện hiện tượng. Video không cho biết thứ tự chính xác của các sự kiện bên trong SpringBoard.

- Bản 57 theo dõi tiến độ mở và đóng của bảng khi có các phương thức hệ thống phù hợp. Viền giảm dần theo cú kéo và ẩn ngay khi đã xác nhận đóng. Một giá trị đích đơn lẻ hoặc tín hiệu kết thúc của lần mở trước không tự bật lại viền. Kéo ngược và hủy vuốt có thể khôi phục viền.
- Thành phần mới kiểm tra kiểu tham số trước khi dùng các phương thức riêng của iOS. Nếu thiếu tín hiệu này, vẫn có thông báo hiển thị của UIKit và quan sát cử chỉ hệ thống sẵn có. Khả năng đồng bộ phụ thuộc phiên bản iOS. Không thêm bộ nhận chạm hay vòng lặp vẽ theo từng khung hình cho viền.
- Khi chỉ có nhiễu kích thước tối đa 1/256 pixel ở ô nguyên, viền dùng lại kích thước đã chấp nhận. Khi đổi vị trí thật, kích thước, kiểu hoặc tỉ lệ màn hình, mã vẫn cập nhật theo hình học mới. Hai bảng tham chiếu yếu được dùng luân phiên và bỏ khi đóng.
- Khi iOS báo mức nhiệt nghiêm trọng hoặc tới hạn, tạm dừng chuyển động của lớp trang trí. Khi nhiệt giảm, hiệu ứng chạy lại theo đồng hồ chung. Các nút, cử chỉ và chức năng ghi hình giữ nguyên. Khi đang theo dõi bảng, có xử lý cảnh báo bộ nhớ và nhiệt để dọn bộ đệm hình học. Đổi kiểu hoặc tắt viền cũng dọn bộ đệm.
- Khi đổi trạng thái quay hoặc phản chiếu màn hình, tiếp tục dùng lại các lớp viền. Giữ nguyên cơ chế điều chỉnh mật độ chuyển màu của Audi và Cực Quang từ bản 56.

## Kết quả và cách đọc

Xem Tests/verification-57.txt để biết điều kiện thử và lệnh chạy. Trong 10.850 thời điểm cố tình cho nội dung biến mất hoặc chưa hiện, mô hình ghi nhận viền thừa ở bản 56 và không ghi nhận lần nào ở bản 57. Đây là tình huống được thiết kế để tái hiện lỗi, không dùng làm tỉ lệ lỗi ngoài thực tế. Cả hai bản đều đủ 5.880 mẫu ô sáng đúng lúc bảng mở ổn định.

Video minh họa gồm ba đoạn phát chậm, mỗi đoạn bốn giây. Dữ liệu của hai bản lấy từ mã quản lý độ sáng chạy trong môi trường thử. Hình nền, nút, quy luật ẩn nội dung và nhịp kéo do chương trình dựng. Mỗi dòng trong Preview/Overlay57/trace56.csv và trace57.csv lần lượt chứa số cảnh, số khung, tiến độ kéo, độ hiện nội dung và độ sáng đích của viền. Không cần video cá nhân để dựng lại.

Chưa cài lên iPhone. Những phép thử này không đo được thời gian dựng khung hình, bộ nhớ, nhiệt độ hoặc pin của SpringBoard. Khi đối chiếu trên thiết bị, dùng cùng kiểu viền, nền, độ sáng và cài đặt cho hai bản. Thử vuốt chậm, vuốt nhanh từ mép dưới, từ đầu bảng và trên lưới, hủy nửa chừng rồi mở lại. Kiểm tra cả khi đang và không đang ghi màn hình, khi mở rộng thanh trượt rồi thu lại, khi khóa và mở khóa máy. Lưu ý cả việc vòng sáng biến mất khi thoát lẫn việc nó trở lại khi hủy vuốt.

## Lịch sử từ 1.2.6-56

# ControllCenter Plus 1.2.6-56

## Vòng sáng trên ô 1×1

Cài một gói đúng môi trường Rootless hoặc RootHide rồi respring. Tên gói, tùy chọn và 7 kiểu viền giữ nguyên. Nếu cần quay lại, dùng bản 55 cùng loại. Đã kiểm tra bằng mã và giải nén gói trên Linux. Chưa chạy trong SpringBoard thật.

Trong video gốc IMG_2327.MOV, khoảng 8,56–9,20 giây có đoạn nền Cài đặt hiện ra trong khi các vòng ở bảy ô nhỏ vẫn sáng. Video được gửi trước bản 55. Mô hình tái hiện được các điều kiện có thể tạo ra hiện tượng tương tự trên mã 55. Cần kiểm tra trực tiếp trên máy để xác định ảnh hưởng của từng nguyên nhân.

### Những chỗ đã sửa

- **Khi nhấn và thả.** Ưu tiên nút, thanh độ sáng hoặc âm lượng có kích thước khớp với ô. Khi iOS co nút quanh tâm, viền giữ kích thước và bán kính trong hệ tọa độ của nút. Chuyển động của nút tác động lên viền đúng một lần. Không bám vào biểu tượng nhỏ bên trong.
- **Khi ẩn ô.** Viền đi theo độ mờ và trạng thái ẩn của nút. Tránh chuyển viền sang lớp cha vẫn sáng. Nếu iOS thay nút thì ưu tiên phần tử khớp đang hiển thị. Nếu lớp nền nằm bên cạnh nút, quy đổi tọa độ trước khi lấy bán kính và khoảng lùi.
- **Khi mở rộng, thu về hoặc thoát.** Loại tín hiệu mở sớm và tín hiệu kết thúc đến muộn hai bên mốc kiểm tra cú vuốt. Vẫn cho phép đảo chiều, hủy vuốt và mở lại. Sự kiện đóng từ mô-đun khác không làm viền hiện giữa lúc phóng to. Nếu chỉ nhận được sự kiện mở từ ô, bộ điều khiển chứa ô vẫn có thể hoàn tất việc đóng.
- **Khi quay màn hình.** Khi iOS báo thay đổi trạng thái ghi, cập nhật mật độ lớp chuyển màu của Audi và Cực Quang ngay trên lớp cũ. Viền cắt giữ tỉ lệ màn hình. Không thêm vòng quét từng khung hình. Không thay đổi công tắc quay hay nội dung ghi.
- **Giảm xử lý lặp.** Bỏ qua sai số tọa độ tối đa 1/256 pixel trên viền nguyên ô, so với kích thước ban đầu. Vẫn dựng lại khi cần đổi hình, tỉ lệ màn hình hoặc kiểu. Dùng lại điểm trên đường viền của Cực Quang, dữ liệu nét sao và các mẫu Sóng Biển. Bộ đệm Sóng Biển chỉ giữ hình học với giới hạn chi phí 1 MiB. Không giữ nút hay lớp hiển thị trong bộ đệm.
- Hai chế độ Connectivity dùng lại mã xử lý chạm và thu gọn của bản 55. Đã chạy lại kiểm thử Tách mô-đun và Đổi bố cục, bao gồm nhấn nhanh, mở AirDrop, gián đoạn và đóng.

### Đọc kết quả

Xem Tests/verification-56.txt để đối chiếu các gói và lệnh. Trong 34.306 phép kiểm tra có các kịch bản cố tình ép trạng thái xấu. Số lần lệch so với kỳ vọng trong bản cũ không phải tỉ lệ lỗi khi sử dụng. Bộ thử hai tỷ cặp kiểm tra các hàm C trên cùng dữ liệu trước và sau, mỗi nửa đặt một trạng thái ghi hình. Chạy lại bằng trình biên dịch khác để đối chiếu, không cộng lần thứ hai vào số trường hợp. Các kiểm tra điểm ảnh dùng bộ vẽ minh họa. Không suy ra FPS, pin hay tần suất treo máy từ các số này.

### Xem thử và kiểm tra trên thiết bị

Demo 15 giây phát chậm ba tình huống, mỗi tình huống 5 giây. Các giá trị độ sáng và tỉ lệ viền lấy từ kết quả chạy mã của hai bản với đối tượng giao diện thay thế. Biểu tượng, đường viền và thời gian thao tác được dựng để dễ so sánh. 60 hình/giây là thông số tệp xuất. Thư mục Preview/Cell56 chứa mã dựng và hai bảng dữ liệu theo thứ tự cảnh, khung, tỉ lệ nút, độ sáng nút, tỉ lệ viền, độ sáng viền. Không cần ảnh cá nhân hay video gốc để dựng lại.

Khi kiểm tra trên iPhone, thử ô đèn pin, độ sáng và âm lượng với từng chế độ Connectivity. Thử giữ, thả, mở rộng, chạm ra ngoài, hủy một lần vuốt, vuốt thoát dứt khoát rồi mở lại. Thực hiện cả khi quay và khi không quay. Quan sát viền trên màn hình chính, khả năng nhận chạm và trạng thái các nút ngay sau khi thu. Để so sánh độ mượt và mức tiêu thụ, cần ghi lại thời gian khung hình và năng lượng trên cùng thiết bị với cùng cài đặt.

## Lịch sử từ 1.2.6-55

# ControllCenter Plus 1.2.6-55

## Thu gọn Connectivity và đồng bộ vòng sáng

Cài một gói đúng với môi trường Rootless hoặc RootHide rồi respring. Bản này giữ mã gói và cài đặt của bản 54. Có thể quay về gói 54 cùng loại nếu cần. Chưa kiểm tra trên SpringBoard thật.

Video IMG_2327.MOV có các khung hình cho thấy hàng ngang chỉ có hai nút trước khi đủ năm nút ở khoảng 7,65 giây. Cột dọc thiếu nút giữa ở 12,53–12,63 giây. Ở khoảng 8,75–9,17 giây, một số vòng sáng nằm trên Cài đặt. Khi kéo vào lại ở khoảng 10,01 giây, vòng sáng xuất hiện trước nội dung. Video chủ yếu cho thấy Đổi bố cục. Tách mô-đun được kiểm tra riêng bằng mã và các tình huống giả lập.

### Thay đổi

- Khi thu gọn, Đổi bố cục có thể đặt nút sớm nếu đúng bộ điều khiển, đúng kích thước thu gọn đã biết và không còn cờ mở rộng. Kiểm tra lại sau khi iOS bố trí. Không thêm chuyển động ngầm cho từng nút.
- Với cả hai chế độ, khi vùng chứa đã ổn định, cập nhật các nút trong cùng giao dịch hiển thị với việc gỡ lớp tạm. Tách mô-đun đợi hiệu ứng đang chạy về đích. Kiểm tra lại nếu iOS ngắt hiệu ứng và bỏ qua tín hiệu kết thúc. Không viền bao cả vùng trống khi chưa có ô tách.
- Khi mở rộng, ẩn các lớp viền của tweak trước khi iOS lấy hình chuyển tiếp. Giữ đồng hồ hiệu ứng trên các ô còn nguyên. Khi thu về, đối chiếu lại vị trí, chỉ dựng lại lớp đã đổi và cho viền hiện dần trong 80 ms nếu không bật Giảm chuyển động. Loại bỏ lượt quét đã được xử lý.
- Cùng một quy tắc ẩn viền cho ô nhỏ, ô lớn và từng phần của nhóm. Theo dõi cử chỉ kéo cạnh có sẵn ở vùng chứa, không chặn chạm. Không thêm bộ nhận dạng mới hay vòng lặp quét màn hình cho viền. Khi iOS báo đóng, đặt độ sáng về 0 và bỏ qua tín hiệu đến trễ. Khi hủy vuốt, khôi phục theo xác nhận của iOS. Có một lần kiểm tra sau 450 ms cho trường hợp iOS từ chối cú vuốt nhanh mà không báo hủy. Đây không phải thời gian chờ để đóng bảng.
- Audi và Cực quang dùng lại bảng màu, quay tuyến tính thay cho 49 mốc góc. Cực quang lấy hai bộ đường chuyển động một lần cho mỗi lần dựng. Chỉ lớp chuyển màu có giới hạn kích thước khi tạo, tối đa 384 px mỗi cạnh khi dùng thường và 320 px khi màn hình đang được ghi hoặc phản chiếu. Đường viền và mặt nạ giữ tỉ lệ màn hình. Tốc độ, bộ màu, bảy kiểu hiệu ứng, độ dày, tùy chọn và tài nguyên được giữ lại. Cần xem trên thiết bị để xác nhận khác biệt hiển thị và hiệu năng.

### Kiểm tra và đọc kết quả

Xem Tests/verification-55.txt. Tests/paired55.py chạy hai quy tắc với cùng mỗi đầu vào, gồm một lần mở, một tình huống khớp kích thước và một lần vuốt có thể bị hủy trước khi đóng. Có hai tỷ cặp, trong đó một tỷ cặp đặt cờ ghi màn hình. Mô hình C gọi các hàm trong Common/Surface55.h và ghi lại giá trị đích của độ sáng. Số lần lớp viền được phép sáng theo quy tắc không phải số khung hình bị lỗi, tỉ lệ gặp lỗi thực tế hay số lượt thử iPhone. Cờ ghi ảnh hưởng đến ngân sách kết cấu và số mốc chuyển động. Mô hình không chạy bộ mã hóa màn hình.

Tests/replay55.py biên dịch mã quản lý viền Objective-C của từng bản với đối tượng thay thế. Bài thử giữ nguyên các ô để đếm số lần dựng lại khi mở rộng rồi thu về. Các ô bị thay hoặc đổi kích thước vẫn cần dựng lại. Khi kéo, bản 55 cập nhật độ sáng cho nhiều ô hơn vì bản 54 chỉ cập nhật ô đơn. Số lần gọi đó được ghi riêng. Không suy ra FPS, điện năng hoặc nhiệt độ từ các phép đếm. Bộ kiểm tra lớp viền cũ đã được cập nhật cho quy tắc chung mới và tình huống giữ lớp ẩn thay vì tháo hết.

Demo dùng đoạn cắt từ video gốc phía trên. Phía dưới minh họa các nút và nền được ghép lại từ clip, chuyển động UIKit được ước lượng và viền dùng hàm hình học của dự án. Video phát chậm bốn lần và dừng ngắn tại điểm cần chú ý. Không có ảnh chụp sau khi cài thật. Để dựng lại, chạy python3 Preview/Return55/render.py IMG_2327.MOV Demo.mp4 với tệp gốc bên ngoài kho mã.

### Kiểm tra trên máy khi có thiết bị

Thử bố cục 4 × 1, 1 × 3, 3 × 1 và 3 × 2, sau đó Tách mô-đun. Kiểm tra khi tắt và bật ghi màn hình, khi Giảm chuyển động bật, khi kéo dở rồi hủy và khi mở liên tiếp hai mô-đun. Quan sát cả hàng nút nhỏ phía dưới trên nền sáng và tối. Cần nhật ký thời gian khung hình và năng lượng trên cùng máy nếu muốn đo mức cải thiện. Không cần thay đổi tùy chọn hiện có để nâng cấp.

## Lịch sử từ 1.2.6-54


## Sửa lỗi khi mở rộng Connectivity

Chọn đúng một gói Rootless hoặc RootHide và respring. Mã gói, tùy chọn, thư mục chủ đề và video vẫn như bản 53. Giữ lại gói 53 cùng loại nếu cần quay về phiên bản trước.

Ảnh người dùng gửi cho thấy bảng sáu nút đã hiện ra. Ảnh không thể cho biết luồng chính của SpringBoard có bị treo hay iOS đã nhận sự kiện chạm chưa. Bản 54 xử lý những tình huống có thể tái hiện ở mức mã trong cả hai chế độ.

- **Tách mô-đun** chỉ theo dõi nhấn giữ khi có ô thu gọn. Khi đã mở, cử chỉ của tweak từ chối nhận lần chạm mới để iOS xử lý. Nếu hiệu ứng còn giữ hình tạm sau khi iOS xác nhận mở, lần chạm sẽ giải phóng hình đó. Khi cửa sổ ẩn hoặc bảng bị đóng giữa chừng, tweak dừng bộ theo dõi và gỡ lớp che do chính nó tạo.
- **Đổi bố cục** khôi phục trạng thái hiển thị của nút gốc trước khi iOS mở rộng. Tweak kiểm tra cả bộ điều khiển và vùng chứa trước và sau lượt bố trí của iOS để tránh áp lưới thu gọn lên sáu nút đang mở.
- **Cả hai chế độ** bỏ qua lệnh trùng và kết quả cũ. Xác nhận đóng thừa không yêu cầu bố trí lại. Khi đã có xác nhận mở của vùng chứa và bảng điều khiển, hết thời gian chờ chỉ gỡ phần hình tạm. AirDrop vẫn chuyển thao tác cho iOS, chỉ yêu cầu mở thêm từ trạng thái thu gọn hợp lệ.
- **Cập nhật cài đặt** phân loại khóa thay đổi trong một lần đối chiếu, gộp lượt duyệt toàn bảng và vẫn làm mới riêng thanh âm lượng ở ngoài bảng. Phần nhấn giữ thu gọn tìm ô và lấy hình học trong cùng một lượt. Giữ nguyên đường chuyển động, các kiểu viền, tài nguyên và tùy chọn.

## Kiểm tra và giới hạn

Xem `Tests/verification-54.txt` để đối chiếu mã SHA-256, kết quả gói và nhật ký thử. Trên Linux, thử 1.000.000.000 kịch bản vòng đời, chia đều hai chế độ. Bộ thử chuyển động riêng dùng 1.000.000.000 kịch bản. Tọa độ ảnh được quy đổi tương đối để kiểm tra đúng vị trí của sáu ô. Các mô hình C dùng các hàm quyết định và hình học chung của tweak. Bộ kiểm tra Objective-C dùng từng đoạn mã đang chạy của tweak với cửa sổ, hàng đợi, hoạt ảnh và đối tượng UIKit giả lập. Số lần kiểm tra không tương đương số lần thử trên iPhone.

Các ca cũ trong bảng sau là tình huống chủ động tạo ra để tìm lỗi. Chúng không đo tỷ lệ bị treo, FPS hoặc độ trễ trên thiết bị.

| Trường hợp mô phỏng | 53 | 54 |
| --- | ---: | ---: |
| Yêu cầu bố trí phát sinh từ 1.000 thông báo đóng thừa | 1.000 | 0 |
| Vào nhánh đặt ô thu gọn trong 64 lượt bố trí lúc mở rộng | 64 | 0 |
| Tác vụ chờ từ 100 báo mở trùng khi bật Giảm chuyển động | 100 | 1 |
| Lượt duyệt khi đổi cài đặt với bảng 100 thành phần và thanh ngoài bảng | 207 | 103 |
| Lượt cập nhật thanh trong cùng bài thử | 6 | 4 |

Máy thật vẫn cần xác nhận thao tác chạm và đóng bảng, đặc biệt khi có các tweak khác cùng tác động đến Trung tâm điều khiển. Chưa có nhật ký treo hay phép đo trực tiếp trên iPhone để khẳng định nguyên nhân duy nhất hoặc bảo đảm hết treo. Nếu lỗi quay lại, ghi nhận phiên bản iOS, chế độ đang bật và nút đã nhấn từ lần xảy ra đó. Không cần cố lặp lại thao tác gây treo.

## Dựng và chạy lại

Trên máy đã thiết lập Clang, ld64, SDK iPhoneOS 16.5, llvm-lipo, ldid và dpkg-deb, dùng các lệnh dưới đây. `Tools/linux-build.sh` cũng hỗ trợ tải các công cụ dựng iOS theo mã kiểm tra trên Debian 13. Phép thử Objective-C trên máy chủ cần thêm GNU Objective-C headers, libobjc và BlocksRuntime. Thêm đường dẫn đến thư mục mã nguồn 53 làm đối số của `Tests/handoff54.py` nếu muốn đối chiếu hai bản.

```bash
bash Tools/build.sh
bash Tools/build.sh --roothide
bash Tests/run.sh
bash Tests/sanitize.sh
python3 -B Tests/handoff54.py
python3 -B Tests/connection54.py 1000000000 8
bash Tests/stress.sh 1000000000 8
python3 -B Tests/verify_release31.py packages/*.deb
python3 -B Tests/verify_posters.py packages/*.deb
```

So sánh đúng cặp gói cùng môi trường bằng `python3 -B Tests/verify54.py ban53.deb ban54.deb`. Kiểm tra dữ liệu video bằng `python3 -B Tests/verify_media_upgrade.py ban53.deb ban54.deb` trên máy có FFmpeg. Các phép kiểm tra gói chỉ giải nén vào thư mục tạm.

---

# ControllCenter Plus 1.2.6-53

## Âm Lượng Độ Sáng 1x1 theo kiểu iOS

Cài đúng gói Rootless hoặc RootHide và respring. Mở Cài đặt → ControllCenter Plus, bật **Trung Tâm Điều Khiển** rồi vào **Âm Lượng Và Độ Sáng**. Công tắc **Âm Lượng Độ Sáng 1x1** nằm ngay dưới **Khi thu gọn**. Bản này bỏ hàng minh họa, hai vòng màu và ô số nổi của bản 52.

- Hai thanh độc lập thu về hai ô vuông 1×1. iOS xử lý thao tác vuốt dọc và phần trắng của thanh. Vuốt lên để tăng, vuốt xuống để giảm.
- **Khi nhấn giữ** vẫn có **Mở dọc** và **Mở ngang**. Tắt 1x1 để dùng lại kích thước 1×2 hoặc 2×1 trước đó. Những thanh đã ghép trong nhóm 2×3 vẫn chiếm trọn một hàng.
- Các thiết lập phần trăm, chú thích và chủ đề được giữ lại. Tắt **Hiện phần trăm** và **Hiện chú thích** nếu chỉ muốn biểu tượng trên thanh. Với biểu tượng hệ thống và hai dòng chữ đều tắt, ô dùng trực tiếp nội dung của iOS.
- Khi bật video nền, thanh trắng bán trong suốt để video vẫn nhìn thấy được. Viền sáng, bo góc và biểu tượng tùy chỉnh tiếp tục theo lựa chọn của người dùng.

## Kiểm tra bản 53

Xem kết quả và mã SHA-256 của hai gói trong `Tests/verification-53.txt`. Các bài thử dùng SDK iPhoneOS 16.5, mô hình C, đối tượng UIKit mô phỏng và giải nén gói trên Linux. Giao diện thực tế và thao tác trên iPhone chưa được xác nhận.

- `bash Tests/run.sh --host-only` và `bash Tests/sanitize.sh` kiểm tra bố cục, vị trí chữ, mức 0–100%, nhóm và hướng mở.
- `bash Tests/square53.sh` chạy mã xử lý thanh với bộ mô phỏng GNU Objective-C. `bash Tests/face37.sh` kiểm tra lớp video và biểu tượng. Hai lệnh cần Clang, GNU Objective-C headers và libobjc.
- Đặt SDKROOT, LD64 và PATH cho công cụ iOS, sau đó chạy `bash Tools/build.sh` và `bash Tools/build.sh --roothide`. Dùng `python3 Tests/verify_release31.py packages/*.deb` để kiểm tra chữ ký và tài nguyên của hai gói.
- Chạy `python3 Tests/verify_square_upgrade53.py ban52.deb ban53.deb` với hai gói cùng loại để kiểm tra cài đặt và đối chiếu phần giao diện đã gỡ.

---

# ControllCenter Plus 1.2.6-51

## Khôi phục viền 1×1 sau thao tác bị ngắt

Bản 51 sửa cách ghi nhớ độ sáng của viền khi Trung tâm điều khiển tạm ẩn hoặc khi người dùng mở rộng một module. Trong mô phỏng bản 50, nếu lần vuốt trước dừng ở độ sáng thấp, các ô 1×1 có thể hiện lại với độ sáng cũ. Khi người dùng tắt rồi bật lại tính năng trong lúc ứng dụng vẫn chạy nền, bản 50 cũng có thể dựng lại viền quá sớm.

- Với bảng đã mở hoàn toàn, bản 51 xóa trạng thái mờ cũ khi tạm ẩn, mở rộng module hoặc tắt viền. Các tín hiệu đến muộn từ cửa sổ ẩn và module đang mở rộng không còn ghi đè lên độ sáng sẽ dùng khi khôi phục.
- Khi đang mở hoặc đóng, bản thử giữ tiến độ thật của thao tác. Nếu có tín hiệu vuốt mới trước khi các lớp viền được gắn lại, tiến độ mới được ưu tiên. Đóng hẳn vẫn tháo các lớp viền và dừng theo dõi cửa sổ.
- Khi bật lại tính năng, bản thử kiểm tra trạng thái chạy nền một lần trước khi dựng viền. Các lượt cập nhật tiến độ không tạo thêm bộ đếm thời gian hoặc vòng lặp vẽ.
- Khi bật Giảm chuyển động, bước xác nhận bảng đã mở bỏ qua hiệu ứng mờ bổ sung.

Mã chạy chỉ thay đổi trong `Runtime/ModuleGlow.m` so với bản 50. Giữ nguyên bảy kiểu, năm mức độ dày, hình học, tốc độ chạy, tùy chọn và mã gói. Chỉ cài một trong hai gói Rootless hoặc RootHide phù hợp với máy rồi respring.

## Kết quả kiểm tra

Bộ thử mới dùng mã điều phối thực với đối tượng UIKit mô phỏng trên Linux. Cùng 20 tình huống được lặp lại với 7 kiểu, 5 mức độ dày và 4 mức tiến độ ban đầu. Mỗi tình huống có 140 lần kiểm tra.

| Nhóm | 1.2.6-50 | 1.2.6-51 |
| --- | --- | --- |
| Các trường hợp khôi phục, tắt/bật, cửa sổ ẩn và chạy nền từng không đạt | 0/980 | 980/980 |
| Các trường hợp đối chiếu, bao gồm vuốt mới, hủy, đóng và cửa sổ khác | 1.820/1.820 | 1.820/1.820 |
| Tổng số đạt | 1.820/2.800 | 2.800/2.800 |

Đây là bài thử chủ đích với các chuỗi sự kiện bất thường. Số lần không đạt ở bản 50 không phản ánh tần suất xảy ra trên iPhone.

Bộ dựng mô phỏng đã kiểm tra 22.400 khung hình ô 1×1 với cạnh 56, 68, 80, 92 và 108 điểm, bốn mức bán kính, bảy kiểu và năm mức độ dày. Không có điểm ảnh thay đổi trong 141.980.160 lượt đối chiếu ngoài đường bao. Phép thử này đánh giá bộ dựng hình học trước khi nén. Core Animation trên thiết bị thực có thể có khác biệt.

Chưa có phép đo FPS, độ trễ hoặc pin trên iPhone. Chưa xác định nguyên nhân cả cụm điều khiển nhảy một khung hình ở giây 16,65 trong bản quay gốc. Bản 51 không di chuyển các module. Video nằm trong phần lịch sử bản 50 minh họa các kiểu viền và không phải bản ghi thiết bị chạy bản 51.

## Chạy lại

Xem mã SHA-256 của gói cài và nhật ký thử trong `Tests/verification-51.txt`. Phần đối chiếu bản 50 ghi lại các tình huống cũ để tiện kiểm tra. Với môi trường đã thiết lập Clang, GNU Objective-C, BlocksRuntime, SDK và các công cụ như hướng dẫn bên dưới, có thể chạy các lệnh sau.

```bash
python3 -B Tests/glow_interrupt51.py
python3 -B Tests/glow_replay50.py
bash Tests/glow_pixels51.sh
bash Tests/glow_hosts45.sh
bash Tests/clip50.sh --sanitize
bash Tests/fade49.sh
bash Tests/run.sh --host-only
bash Tests/sanitize.sh
bash Tools/build.sh
bash Tools/build.sh --roothide
python3 -B Tests/verify_release31.py packages/*.deb
```

Để tái hiện lỗi cũ, truyền đường dẫn thư mục nguồn bản 50 vào `Tests/glow_interrupt51.py`. Bài thử đối chiếu sẽ trả mã 1 khi phát hiện tình huống không đạt.

---

# ControllCenter Plus 1.2.6-50

## Viền sáng của ô 1×1

Trong bản quay IMG_2312.MOV, viền của bảy ô vuông nhỏ vẫn hiện trên trang Cài đặt sau khi nội dung các ô đã mờ hết. Hiện tượng này xuất hiện ở cả bảy kiểu. Thời điểm dễ thấy là khoảng giây 4,2 với Audi 7 Màu và giây 19,7 với Hoa Anh Đào. Viền Hoa Anh Đào cũng hiện sớm khi mở lại ở giây 20,33.

Mình đã so sánh 129 khung hình trong bảy đoạn sau khi đóng với từng khung hình Cài đặt sạch tương ứng. Vùng lưới được thu nhỏ còn 443 × 820 để so sánh. Một điểm được tính là thay đổi rõ khi chênh lệch ở ít nhất một kênh màu lớn hơn 58 trên thang 255. Ngưỡng nhận diện một vùng là hơn 15 điểm. Cả 129 khung đều có tín hiệu tại bảy ô 1×1. Bốn vùng đối chiếu chứa các module lớn không có điểm nào vượt ngưỡng. Kết quả chỉ mô tả các đoạn đã chọn của video gốc, chưa chứng minh mọi cấu hình iOS đều giống nhau.

### Cách hoạt động

- Bản 50 ưu tiên kích thước một ô do chính lưới cung cấp, sau khi kiểm tra kiểu dữ liệu của phương thức iOS. Khi không có số đo hợp lệ, bản thử dùng hình dạng và kích thước để nhận diện ô vuông nhỏ. Các nút Kết nối đã tách được xét riêng.
- Ô 1×1 dùng bề mặt nút hoặc khung nội dung khớp vị trí. Viền theo độ mờ của bề mặt thật. Khung vẽ nằm trong vùng giao với nền module. Bản 50 cho phép sai số làm tròn nhỏ và loại bỏ biểu tượng nằm lọt bên trong.
- Chỉ ô 1×1 nhận thêm thay đổi độ sáng từ tiến độ vuốt. Các ô lớn giữ chuyển động do iOS điều khiển. Khi kéo ngược, viền tiếp tục theo cùng một đường cong. Khi tiến độ chạm vùng tắt, hiệu ứng mờ dự phòng kết thúc ngay.
- Nếu iOS thiếu tín hiệu, bản thử có thể dùng lại độ hiển thị mà phần hình nền đã đo cho lưới. Cơ chế này không tự khởi chạy video. Nếu chỉ có thông báo bắt đầu hoặc kết thúc, Core Animation thực hiện chuyển tiếp ngắn.
- Khi chỉ đổi vị trí của ô, bản thử giữ đường chạy và pha của viền. Khi đổi kích thước, bán kính, kiểu hoặc độ dày, bản thử tính lại hình dạng. Một ô thông thường dùng chung một lớp cho viền và khung cắt. Ba hàng ghép vẫn có vùng cắt riêng.
- Khi cửa sổ Trung tâm điều khiển bị ẩn, ứng dụng chuyển nền, module mở rộng, tính năng bị tắt hoặc thao tác đóng kết thúc, các lớp viền được tháo ra. Bộ theo dõi cửa sổ chỉ đăng ký khi bảng đang hoạt động và tính năng được bật. Phần sửa không bổ sung vòng lặp vẽ, bộ định giờ hay CADisplayLink.

### Cài đặt và video

Chọn đúng một gói Rootless hoặc RootHide theo môi trường đang dùng rồi respring. Bản 50 giữ nguyên mã gói, bảy kiểu viền, năm mức độ dày và các khóa cài đặt. Video minh họa riêng từng kiểu trên một ô 1×1 và có thêm một ô 2×1 đối chiếu. Trong cài đặt thực, một kiểu được dùng chung cho các ô. Nhạc và hình nền minh họa chỉ nằm trong phần demo.

| Mốc trong demo | Thao tác minh họa |
| --- | --- |
| 0,0 giây | Đối chiếu bảy kiểu viền |
| 2,5 giây | Đóng và mở nhanh hai lần |
| 7,5 giây | Giữ ở nửa hành trình rồi mở lại |
| 12,5 giây | Đổi hướng khi chưa vuốt hết |
| 16,0 giây | Đóng hẳn rồi mở lại |

Hai thanh bên dưới minh họa tiến độ mở và độ sáng đặt cho lớp viền trước khi ghép với nền. Video dùng công thức hình học và độ sáng của bản 50, chuyển động tay giả lập và bộ dựng riêng. Tốc độ 60 khung hình/giây là thông số xuất video.

### Kết quả kiểm tra

| Phép thử trên Linux | Kết quả |
| --- | --- |
| 70 lượt kéo, dừng và đổi hướng với 7 kiểu, 5 mức dày, tần số mô hình 60 và 120 Hz | 6.370 mẫu đầu vào, 4.760 mẫu đổi độ sáng |
| Cùng bố cục 7 ô nhỏ, 5 ô lớn và 3 hàng ghép | Hàm cập nhật độ sáng được gọi 33.320 lần ở bản 50 và 71.400 lần ở bản 49, giảm 53,3% |
| 17.500 lượt bố cục giữ nguyên kích thước và hình dạng | Không tạo khóa hoặc dựng lại viền khi chỉ dịch chuyển |
| 2.240 lần đổi kích thước | Một lớp viền trên mỗi ô thông thường, bán kính giới hạn theo cạnh ngắn |
| 3.500 lượt cập nhật khi chạy nền | Không dựng lại viền trong mô hình cửa sổ |
| Bộ dựng mô phỏng hình học | 7.840 khung ô ở năm mức dày, không có điểm ảnh nào bị thay đổi ngoài vùng kiểm tra |
| Video demo | 1.200 khung hình, 124 khung ở trạng thái đóng hoàn toàn |

Các số liệu về lần gọi hàm không tương đương với phần trăm giảm tiêu thụ pin hay tăng tốc độ khung hình. Chưa đo điện năng, nhiệt độ, độ trễ và tốc độ thực trên iPhone. Hiện tượng cả cụm điều khiển nhảy một khung hình ở giây 16,65 của video gốc vẫn chưa rõ nguyên nhân. Bản sửa này giữ nguyên vị trí các module của hệ thống.

### Kiểm tra lại

Xem nhật ký và SHA-256 trong `Tests/verification-50.txt`. Các bài thử Objective-C dùng giao diện mô phỏng. Phép thử clip chạy đoạn mã gắn, cập nhật và tháo lớp của sản phẩm, thay bộ vẽ Core Animation bằng đối tượng thử. Có thể chạy các lệnh sau trên máy đã thiết lập SDK và công cụ như hướng dẫn các bản trước.

```bash
bash Tests/run.sh --host-only
bash Tests/sanitize.sh
bash Tests/glow_hosts45.sh
bash Tests/fade49.sh
bash Tests/clip50.sh --sanitize
python3 -B Tests/glow_replay50.py
bash Tests/glow_pixels48.sh
bash Tools/build.sh
bash Tools/build.sh --roothide
python3 -B Tests/verify_release31.py packages/*.deb
bash Preview/Glow50/demo.sh Demo-1x1.mp4
```

Để so sánh hai bản, truyền thêm thư mục mã nguồn 49 cho `Tests/glow_replay50.py`. Để đo lại phần viền còn sót, chạy `python3 -B Tests/recording50.py IMG_2312.MOV` với bản quay gốc. Mã nguồn và gói cài không chứa video cá nhân. Khi dựng demo cần FFmpeg, g++, NumPy, SciPy, Pillow và các phông Inter, Manrope và DM Mono. Có thể đặt biến môi trường `FONT_ROOT` theo cấu trúc thư mục trong `Preview/Glow50/plates.py`.

Khi kiểm tra trên máy thật, ưu tiên vuốt nhanh liên tục, kéo rồi giữ tay, đảo chiều, nhấn giữ ô để mở rộng, khóa màn hình và bật lại. So sánh cùng mức sáng màn hình và cùng cấu hình hình nền khi đo năng lượng với Instruments.

---

# ControllCenter Plus 1.2.6-49 · Bản thử nghiệm

## Viền sáng khi đóng và mở Trung tâm điều khiển

Trong video đã kiểm tra, bảy ô nhỏ vẫn sáng khi nội dung các ô biến mất. Hiện tượng lặp lại ở cả bảy kiểu viền. Khi mở lại, viền có thể xuất hiện trước các ô. Bản 48 dựng viền ở lớp bao ngoài và chờ thao tác đóng hoàn tất mới tháo viền. Trên một số ô nhỏ, lớp bao này có thể vẫn sáng khi phần nội dung đã mờ hết.

| Kiểu viền | Đoạn thấy rõ viền trên nền tối trong bản quay gốc |
| --- | --- |
| 3 Trắng Nối Đuôi | 0,99–1,44 giây |
| Audi 7 Màu | 4,08–4,48 giây |
| Cực Quang | 7,75–8,09 giây |
| Song Tinh | 10,98–11,36 giây |
| Mưa Sao Băng | 14,02–14,42 giây |
| Sóng Biển | 17,06–17,46 giây |
| Hoa Anh Đào | 19,50–19,90 giây |

Các mốc là khoảng quan sát trên video, làm tròn đến 0,01 giây. Ở giây 20,33, viền Hoa Anh Đào hiện sớm khi mở lại. Ở giây 16,65, cả cụm điều khiển dịch lên trong một khung hình. Chưa xác định được nguyên nhân của chuyển động cả cụm. Bản này giữ nguyên tọa độ của các ô.

## Thay đổi

- Với ô vuông nhỏ, ưu tiên bề mặt nút hoặc khung nội dung có cùng kích thước và tọa độ với khung gốc. Nếu không khớp, dùng lại khung ban đầu. Cách tính góc bo và giới hạn viền của bản 48 vẫn áp dụng.
- Khi iOS cung cấp tiến độ vuốt, dùng một đường cong hai chiều cho độ sáng của viền. Viền tắt ở mức mở 13% trở xuống và sáng đủ từ 87%. Các lớp viền cập nhật trong cùng một giao dịch Core Animation. Không dựng lại đường chạy ở từng mốc vuốt.
- Khi thiếu tiến độ, cho viền hiện trong 180 ms hoặc mờ đi trong 140 ms. Khi đổi hướng giữa chừng, lấy độ sáng đang hiển thị để tiếp tục. Nếu hệ thống hủy thao tác, khôi phục trạng thái thích hợp và bỏ kết quả của các lần vuốt cũ.
- Ngăn việc dựng lại viền do các lần cập nhật bố cục đã xếp hàng trong khi đóng. Phần sửa không bổ sung bộ định giờ, bộ nhận dạng cử chỉ hay CADisplayLink.
- Giữ nguyên bảy kiểu, năm mức độ dày và dữ liệu cài đặt của bản 48. Chỉ cài một gói phù hợp với môi trường Rootless hoặc RootHide.

## Video so sánh và kiểm thử

Video 1.2.6-49 dài 32,5 giây, 1080 × 1920, xuất ở 60 khung hình/giây. Cột trái là các đoạn cắt từ video gốc. Cột phải mô phỏng việc điều chỉnh độ sáng quanh bảy ô, dùng các khung hình Cài đặt sạch và màu lân cận để tái tạo phần bị viền che. Phần quay chậm bắt đầu ở giây 2,5 và 7,5. Từ giây 12,5, video lần lượt so sánh cả bảy kiểu ở tốc độ thực. Mục đích của video là minh họa chuyển động mong muốn. Đây chưa phải bản quay từ thiết bị đã chạy bản thử nghiệm. Tệp video cá nhân không nằm trong mã nguồn hoặc hai gói cài đặt.

Kiểm tra trên Linux bằng bộ thử C, các đối tượng UIKit và Core Animation giả lập, ASan, UBSan, phân tích tĩnh, kiểm tra chữ ký và thử giải nén khi nâng cấp. Xem nhật ký trong `Tests/verification-49.txt`. Cần kiểm tra thêm trên iPhone về tốc độ hiển thị, thao tác vuốt nhanh, kéo nửa chừng rồi thả, nhấn giữ để mở rộng, đổi hướng vuốt và bật hoặc tắt video nền.

Có thể chạy lại bằng các lệnh sau trong môi trường đã thiết lập công cụ tương ứng.

```bash
bash Tests/run.sh --host-only
bash Tests/sanitize.sh
bash Tests/glow_hosts45.sh
bash Tests/fade49.sh
bash Tests/glow_pixels48.sh
bash Tools/build.sh
bash Tools/build.sh --roothide
python3 -B Tests/verify_release31.py packages/*.deb
```

Bài thử điểm ảnh và bộ dựng trong `Preview/Glow48` dùng mô hình hình học chung với bản 48. Các ghi chú dưới đây là lịch sử những phiên bản trước.

---

# ControllCenter Plus 1.2.6-48

## Viền sáng theo cạnh và góc module

Bản 48 giữ bảy kiểu của bản 47 và năm mức độ dày. Viền nền dùng cùng kích thước, vị trí, bán kính và kiểu bo góc với lớp nền nhận diện được. Cả viền và quầng sáng được giới hạn trong khung đó. Độ dày viền được căn theo điểm ảnh màn hình. Khi tăng kích thước sao hoặc hoa, đường viền vẫn bám mép.

- Bỏ hệ số tăng bán kính 6%. Lấy mẫu góc bo liên tục trên một lớp trắng riêng, lưu lại theo kích thước và dùng khoảng cách dọc đường cong để tính vị trí. Lớp lấy mẫu không chứa nội dung màn hình của người dùng.
- Tách quỹ đạo tâm sao và hoa để giảm hiện tượng chậm lại khi qua góc nhỏ. Tăng số điểm theo chu vi và độ cong. Sóng Biển dùng cùng mốc thời gian cho đỉnh sóng và độ sáng của nó.
- Nhóm 2×3 dùng một đường viền và cùng nhịp cho ba hàng. Các ô Kết nối đã tách có khung riêng. Khi bố cục thay đổi, hệ thống gom các yêu cầu cập nhật khung trước khi tính lại.
- Mã lưu của bảy kiểu và cấu trúc Cài đặt giữ nguyên so với bản 47.

## Cài đặt và xem thử

Chỉ cài một gói DEB tương ứng với Rootless hoặc RootHide, sau đó respring. Mở **Cài đặt → ControllCenter Plus → Trung Tâm Điều Khiển → Viền Sáng Chuyển Động**, bật **Viền Sáng Module** rồi chọn kiểu và độ dày. Khi cài mới, bật tinh chỉnh chính trước. Mức mặc định là 2.

Video dọc 1080 × 1920, 60 khung hình/giây, dài 67,5 giây. Phần trình diễn từng kiểu dùng mức 3. Từ 00:57,5, cả bảy kiểu xuất hiện cùng lúc và lần lượt đổi từ mức 1 đến 5. Video mô phỏng dùng chung công thức hình học với mã iOS. Nhạc chỉ có trong video.

| Kiểu | Điểm mới | Mốc trong video |
| --- | --- | --- |
| 3 Trắng Nối Đuôi | Ba đốm trắng có quầng xanh nhạt và đuôi thuôn, độ sáng giảm dần từ đốm trước đến đốm sau. | 00:05 |
| Audi 7 Màu | Bảy màu xoay liên tục quanh viền, với một đường phản sáng mảnh ở giữa. | 00:12,5 |
| Cực Quang | Hai dải xanh ngọc và tím uốn lượn lệch pha, có lúc giao nhau rồi tách ra. | 00:20 |
| Song Tinh | Hai ngôi sao xanh và hồng đi ngược chiều, sáng lên khi gặp nhau. | 00:27,5 |
| Mưa Sao Băng | Bốn sao xanh và vàng di chuyển ở hai tốc độ. Hai nhóm hạt nhỏ nhấp nháy xen kẽ. | 00:35 |
| Sóng Biển | Hai đợt sóng lệch nhau nửa chu kỳ chạy từ giữa cạnh trên xuống hai bên, mỗi đợt có điểm sáng ở đầu sóng. | 00:42,5 |
| Hoa Anh Đào | Hoa hồng năm cánh xoay nhẹ, có nhụy vàng và một cánh nhỏ bay theo sau. | 00:50 |

## Kết quả và phạm vi kiểm tra

Các phép thử chạy trên Linux. Tệp `Tests/verification-48.txt` ghi kết quả cùng mã SHA-256 của hai gói và video.

- Đã thử 32.760 tổ hợp của 7 kiểu, 12 kích thước, 39 bán kính từ 0 đến 38 pt, 5 mức độ dày và 2 tỉ lệ màn hình. Đã kiểm tra thêm quỹ đạo trên mô hình 60 và 120 Hz, 1.200 biên góc tổng hợp, 1.000 lượt mở đóng với đối tượng Objective-C giả lập, gói cài đặt và dữ liệu nâng cấp mẫu.
- Đã đối chiếu 7.840 khung module do bộ dựng video tạo ra trước khi nén. Không có điểm ảnh kiểm tra nào ngoài đường bo bị hiệu ứng thay đổi. Phép đo này dùng riêng lớp hiệu ứng và loại trừ các hạt sáng trang trí nền video.
- Chưa đo trực tiếp trên iPhone. Nếu không nhận diện được bán kính hệ thống, mã dùng 19 pt trừ khi đã đặt bán kính tùy chỉnh. Khi góc quá nhỏ hoặc không lấy được mẫu bo liên tục, đường chạy dùng cung tròn bên trong lớp cắt. Hình dạng hiển thị và tốc độ thực tế còn tùy thiết bị, phiên bản iOS và giao diện đi kèm.

Để đối chiếu trên máy, thử mức 1, 3 và 5 với góc hệ thống, góc vuông và góc bo lớn. Quan sát bốn góc, chỗ nối giữa ba hàng, thanh trượt và các ô Kết nối tách rời trong hai vòng chạy. Thử cả nền sáng, tối và video. Kéo mở, nhấn giữ để mở rộng, thu lại, đổi hướng màn hình rồi đóng Trung tâm điều khiển. Xem có viền cũ còn sót, lệch khung hoặc giật ở điểm nối vòng hay không.

## Dựng và kiểm tra

- Dựng cả hai gói trên Linux bằng `bash Tools/linux-build.sh`. Bản phát hành dùng Clang 22.1.8 và iPhoneOS 16.5 SDK, đích iOS 15.0.
- Chạy `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh` và `bash Tests/glow_hosts45.sh`. Lệnh cuối cần Clang, GNU libobjc và BlocksRuntime.
- Kiểm tra điểm ảnh của bản mô phỏng bằng `bash Tests/glow_pixels48.sh` với g++ và OpenMP.
- Dựng video bằng `bash Preview/Glow48/demo.sh` với g++ và OpenMP, FFmpeg có libx264 và AAC, Python 3 có Pillow, NumPy, SciPy cùng Node.js có sharp. Đặt biến `CCP_FONT_DIR` trỏ tới thư mục chứa Inter_400Regular.ttf và Inter_700Bold.ttf. Công cụ dựng video nằm riêng trong mã nguồn.

## Lịch sử phát hành

# ControllCenter Plus 1.2.6-47

## Viền sáng chuyển động

Bản 47 tinh chỉnh 7 kiểu viền. Hai lựa chọn Nhịp Tim và Đường Đua LED đã được gỡ khỏi Cài đặt và bộ vẽ hiệu ứng.

| Kiểu | Điểm mới | Mốc trong video |
| --- | --- | --- |
| 3 Trắng Nối Đuôi | Ba đốm trắng có quầng xanh nhạt và đuôi thuôn, độ sáng giảm dần từ đốm trước đến đốm sau. | 00:05 |
| Audi 7 Màu | Bảy màu xoay liên tục quanh viền, với một đường phản sáng mảnh ở giữa. | 00:12,5 |
| Cực Quang | Hai dải xanh ngọc và tím uốn lượn lệch pha, có lúc giao nhau rồi tách ra. | 00:20 |
| Song Tinh | Hai ngôi sao xanh và hồng đi ngược chiều, sáng lên khi gặp nhau. | 00:27,5 |
| Mưa Sao Băng | Bốn sao xanh và vàng di chuyển ở hai tốc độ. Hai nhóm hạt nhỏ nhấp nháy xen kẽ. | 00:35 |
| Sóng Biển | Hai đợt sóng lệch nhau nửa chu kỳ chạy từ giữa cạnh trên xuống hai bên, mỗi đợt có điểm sáng ở đầu sóng. | 00:42,5 |
| Hoa Anh Đào | Hoa hồng năm cánh xoay nhẹ, có nhụy vàng và một cánh nhỏ bay theo sau. | 00:50 |

Từ 00:57,5, video đặt cả 7 kiểu cạnh nhau ở từng mức độ dày từ 1 đến 5. Mỗi mức xuất hiện trong 2 giây. Video là bản mô phỏng dùng chung công thức hình học với tweak. Màu, bóng, tốc độ hiển thị thực tế và cách bo góc có thể khác trên iPhone. Nhạc chỉ có trong video.

## Cài đặt và nâng cấp

Chọn một gói DEB đúng với môi trường Rootless hoặc RootHide của máy. Sau khi cài, respring rồi mở **Cài đặt → ControllCenter Plus → Trung Tâm Điều Khiển**. Bật tinh chỉnh, vào **Viền Sáng Chuyển Động** và bật **Viền Sáng Module**. Chọn kiểu và độ dày rồi mở Trung tâm điều khiển để xem. Khi cài mới, viền mặc định tắt và độ dày mặc định là 2. Video minh họa từng kiểu ở mức 3.

Bản 47 giữ nguyên mã lưu 0, 1, 2, 3, 5, 6 và 8 của bảy kiểu còn lại. Nếu máy lưu mã 4 hoặc 7, giao diện và bộ vẽ sẽ cùng dùng 3 Trắng Nối Đuôi. Không ghi đè thiết lập cũ lúc cài. Khi chọn một kiểu khác, mã lưu vẫn tương thích với bản 46.

## Kiểm tra

Hai gói dùng SDK iPhoneOS 16.5, đích iOS 15.0, chứa cả arm64 và arm64e. Xem kết quả trong `Tests/verification-47.txt`. Đã kiểm tra mã C, bộ điều phối bằng đối tượng Objective-C giả lập, phân tích tĩnh, chữ ký, tài nguyên trong gói và giải nén thử trên dữ liệu mô phỏng. Chưa chạy trên iPhone thật. Trên máy, nên thử cả giao diện sáng và tối, các nhóm 2×3, Connectivity tách rời, thanh trượt, video nền, thao tác nhấn giữ và đóng mở liên tục.

- Dựng cả hai gói trên Linux bằng `bash Tools/linux-build.sh`.
- Kiểm tra logic bằng `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh` và `bash Tests/glow_hosts45.sh`. Phép thử cuối dùng Clang, GNU libobjc và BlocksRuntime.
- Kiểm tra lựa chọn sau nâng cấp bằng `python3 Tests/glow_upgrade47.py old.deb new.deb` với gói 46 và 47 cùng kiến trúc.
- Dựng lại video bằng `bash Preview/Glow48/demo.sh`. Cần g++ có OpenMP, FFmpeg có libx264 và AAC, Python 3 với Pillow, NumPy, SciPy, Node.js với sharp. Đặt biến `CCP_FONT_DIR` trỏ tới thư mục có `Inter_400Regular.ttf` và `Inter_700Bold.ttf`. Các công cụ dựng video chạy riêng và không nằm trong DEB.

## Lịch sử phiên bản

# ControllCenter Plus 1.2.6-46

## Viền Sáng Chuyển Động

Cài đúng một gói cho môi trường Rootless hoặc RootHide rồi respring. Trong Cài đặt → ControllCenter Plus, bật **Trung Tâm Điều Khiển**. Mở **Viền Sáng Chuyển Động** ngay dưới **Trung Tâm Điều Khiển Không Cần Mount**.

- **Viền Sáng Module** mặc định tắt khi cài mới. Bản cập nhật dùng lại công tắc, độ dày và kiểu đã lưu.
- **Độ Dày Viền Sáng** có nút −/+ từ 1 đến 5, mặc định 2.
- **Kiểu Viền Sáng** mở danh sách 9 lựa chọn. Dấu tích chỉ kiểu đang dùng. Quay lại trang trước để thấy tên đã chọn. Mở Trung tâm điều khiển để xem trực tiếp trên module.
- Đã bỏ phần xem trước khỏi cả hai trang. Mã vẽ viền chỉ được liên kết vào tweak. Cài đặt không nạp bộ hiệu ứng.
- Đổi kiểu và độ dày dùng thông báo cập nhật sẵn có, không cần respring sau mỗi lần đổi.

| Giá trị lưu | Kiểu | Chuyển động |
| --- | --- | --- |
| 0 | 3 Trắng Nối Đuôi | Ba đốm trắng có đuôi chạy dọc mép trong. Đây là kiểu mặc định. |
| 1 | Audi 7 Màu | Dải bảy màu liền nhau xoay quanh module. |
| 2 | Cực Quang | Hai dải xanh tím đan vào nhau. |
| 3 | Song Tinh | Hai sao xanh và hồng chạy ngược chiều, sáng hơn khi gặp nhau. |
| 4 | Nhịp Tim | Xung đỏ hồng chạy theo nhịp quanh viền. |
| 5 | Mưa Sao Băng | Bốn đốm sáng có đuôi chạy ở hai tốc độ cùng các chấm bạc nhấp nháy. |
| 6 | Sóng Biển | Hai vệt xanh tách ở giữa cạnh trên rồi gặp nhau ở cạnh dưới. |
| 7 | Đường Đua LED | Dải đèn chia đoạn chuyển từ cam đến vàng và thay đổi tốc độ. |
| 8 | Hoa Anh Đào | Hoa năm cánh xoay nhẹ và di chuyển dọc viền hồng. |

## Bố cục

Viền được tính theo chiều rộng, chiều cao và độ bo của ô. Mã nhận diện khung module gốc, không dựa vào danh sách tên ứng dụng. Nhóm 2×3 ghép ba phần của cùng một đường chạy. Các ô Connectivity tách rời nhận viền riêng theo kích thước thực tế. Ô ẩn được bỏ qua. Khi iOS chuyển sang giao diện nhấn giữ mở rộng, hiệu ứng tạm dừng và trở lại khi thu gọn. Khi đóng bảng, các lớp viền được gỡ. Core Animation điều khiển chuyển động, không cần bộ hẹn giờ vẽ từng khung hình.

## Kiểm tra trên thiết bị

1. Thử bật, tắt công tắc tổng và công tắc viền. Lần lượt chọn 9 kiểu và 5 mức độ dày. Kiểm tra dấu tích, tên kiểu sau khi quay lại và giá trị sau khi đóng Cài đặt.
2. Thử ô 1×1, các module 2×1, nhóm 2×3 và Connectivity 4×1, 1×3, 3×1, 3×2, 3×3. Thử cả hai hướng màn hình và các mức bo góc. Nhóm ba hàng cần có một viền chung và không có đường ngang ở hai chỗ nối.
3. Tách Connectivity, kéo đổi vị trí, ẩn và đổi cỡ từng ô. Thử bật video nền, chủ đề không cần mount, biểu tượng DIY, Focus, thanh âm lượng và độ sáng ngang/dọc. Kéo thanh, nhấn giữ, thu gọn rồi đóng và mở lại bảng.
4. Nếu gặp xung đột, tắt Viền Sáng Module. Ghi lại kiểu jailbreak, phiên bản iOS, module, chủ đề và các tweak khác có thay đổi bố cục.

## Dựng và kiểm thử

Dùng `bash Tools/linux-build.sh` trong môi trường Linux tương thích hoặc thiết lập SDKROOT, LD64 và công cụ như mô tả trong `Tools/build.sh`, sau đó chạy `bash Tools/build.sh` và `bash Tools/build.sh --roothide`. Dự án cũng có Makefile Theos. Chạy `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh` và `python3 Tests/verify_release31.py packages/*.deb`. Kiểm tra điều phối module bằng `bash Tests/glow_hosts45.sh` khi có Clang, libobjc GNU và BlocksRuntime.

Xem `Tests/verification-46.txt` để biết các phép thử đã chạy. Đây là kết quả trên Linux, bao gồm mô hình hình học, đối tượng giả lập và giải nén thử. Chưa xác nhận trên iPhone thật về cách Core Animation hiển thị, độ mượt, pin hoặc khả năng phối hợp với mọi module bên thứ ba.

---

# ControllCenter Plus 1.2.6-44

## Kiểm tra Công Tắc Tổng trong Video Trung Tâm Điều Khiển

Bản 43 đã dừng phát và gỡ lớp nền khi tắt. Nếu thao tác tắt tới lúc còn nhiều yêu cầu chờ đọc tệp, các yêu cầu cũ có thể tiếp tục giải mã ảnh, đọc thông tin video hoặc tìm bản nhẹ. Kết quả bị bỏ qua khi trả về luồng chính.

Bản 44 đánh dấu các yêu cầu chờ khi bỏ toàn bộ bộ nhớ đệm của clip. Trước khi xử lý, tác vụ kiểm tra xem yêu cầu còn hiệu lực không. Bật lại ngay với cùng clip vẫn tạo lượt mới. Một lượt đọc mà hệ thống đã bắt đầu có thể hoàn tất. Cách xử lý này cũng áp dụng khi bỏ bộ nhớ đệm lúc ứng dụng chuyển sang nền hoặc nhận cảnh báo bộ nhớ trong lúc bảng đang đóng.

Giao diện, tên tùy chọn, giá trị đã lưu, thư viện và vị trí 15 mục video giống bản 43. Khi nâng cấp từ bản 43, trạng thái đã lưu của Công Tắc Tổng được giữ nguyên. Nếu chưa từng lưu giá trị, công tắc mặc định tắt.

## Kiểm tra lại

- Chạy `python3 Tests/video_jobs44.py` trên Linux để kiểm tra các điều kiện trước khi đọc tệp. Có thể truyền đường dẫn thư mục mã nguồn bản 43 làm đối số để đối chiếu. Phép thử thay các lệnh đọc bằng bộ đếm, giữ công việc cũ trong hàng đợi và cho chạy sau khi xóa bộ nhớ đệm. Trong kịch bản này số lần gọi đọc ảnh, thông tin clip và bản nhẹ lần lượt là 16, 4, 14 ở bản 43 và 0, 0, 0 ở bản 44. Đây là số liệu mô phỏng, chưa đo mức pin, FPS hoặc thời gian trên iPhone.
- Chạy `python3 Tests/video_master43.py --sanitize` để kiểm tra cả hai tiến trình mô phỏng và điều kiện hủy yêu cầu cũ. Xem kết quả chi tiết trong `Tests/verification-44.txt`.
- Trên iPhone, cài đúng một gói và respring. Bật Công Tắc Tổng cùng vài mục video. Tắt ngay rồi mở Trung tâm điều khiển, kiểm tra nền đã biến mất và thanh âm lượng vẫn kéo được. Bật lại, kiểm tra chỉ những mục đã chọn mới hiện nền. Thử lại khi một video được dùng chung và khi bật tiết kiệm pin.

---

# ControllCenter Plus 1.2.6-43

## Công Tắc Tổng cho Video Trung Tâm Điều Khiển

Sau khi cập nhật, vào **Cài đặt → ControllCenter Plus → Video Trung Tâm Điều Khiển** và bật **Công Tắc Tổng**. Công tắc mới mặc định tắt, kể cả khi nâng cấp từ bản 42. Công tắc **Trung Tâm Điều Khiển** ở trang chính vẫn cần bật để tweak hoạt động.

- Khi bật, 15 mục cũ hiện lại. Chỉ những mục đã bật riêng và có ảnh hoặc video hợp lệ mới dùng nền đã chọn. Công tắc **Video Trung Tâm Điều Khiển** ngay bên dưới vẫn chỉ điều khiển nền toàn màn hình.
- Khi tắt, danh sách thu gọn. Tweak gỡ nền ảnh và video, dừng phát, xóa hàng đợi tạo bản video nhẹ và yêu cầu hủy lượt chuyển đổi đang chạy. Tệp gốc, video nhẹ đã lưu, trạng thái từng mục và lựa chọn lớp dự phòng của Volume vẫn được giữ.
- Tùy chọn mới dùng khóa `ccbVideoMasterEnabled`. Mã lưu của 15 mục cũ vẫn từ 00 đến 14. Thư viện lấy tên theo mã của từng mục để tránh lệch tên khi thêm hàng mới.

## Cách thử trên iPhone

1. Cài đè một gói tương ứng với Rootless hoặc RootHide rồi respring. Giữ nguyên thư viện và tùy chọn cũ.
2. Bật Công Tắc Tổng. Kiểm tra lại các mục đã chọn. Thử bật riêng Video Connectivity và Video Volume, để một mục khác tắt. Đóng rồi mở Trung tâm điều khiển.
3. Tắt Công Tắc Tổng và mở lại bảng. Kiểm tra cả nền chung, các ô thu gọn và ô âm lượng mở rộng. Thử kéo thanh âm lượng, đổi độ sáng và bật tắt tiết kiệm pin. Kiểm tra kích thước Connectivity vẫn giữ nguyên.
4. Bật lại Công Tắc Tổng. Đối chiếu ảnh, video và trạng thái từng mục với bước 2. Thử đóng rồi mở lại Cài đặt để kiểm tra lưu trạng thái.

## Kiểm thử

Kết quả trong `Tests/verification-43.txt` là kiểm thử trên máy Linux. Mô phỏng không xác nhận được cách UIKit hiển thị, thời điểm iOS cấp quyền phát hoặc xung đột với tweak khác trên iPhone thật.

- Chạy `python3 Tests/video_master43.py` và `python3 Tests/video_master43.py --sanitize` với Clang và GNU libobjc. Bộ thử dùng các nhánh chọn nguồn, dừng phát và hủy chuẩn bị video trong mã sản phẩm. Giao diện, dịch vụ iOS và bộ giải mã được thay bằng đối tượng mô phỏng.
- Chạy `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh`, `bash Tests/power39.sh` và `python3 Tests/replay31.py` để kiểm thử các chức năng liên quan.
- Dùng `bash Tools/linux-build.sh` hoặc dùng môi trường đã cài SDK và chạy `bash Tools/build.sh` cùng `bash Tools/build.sh --roothide`. Chạy `python3 Tests/verify_release31.py packages/*.deb` để đối chiếu cả hai gói.

---

# ControllCenter Plus 1.2.6-42

## Hai kích thước mới cho Connectivity

Thanh **Kích thước** vẫn nằm trên một hàng. Bốn lựa chọn đầu giữ nguyên thứ tự và giá trị đã lưu. Bản 42 thêm **3 × 2** và **3 × 3** vào cuối thanh. Giá trị mặc định vẫn là 4 × 1.

Kích thước tính theo số cột và số hàng mà ô chiếm trong Trung tâm điều khiển. Với sáu nút kết nối của iOS, cả hai bố cục mới đều xếp ba nút mỗi hàng. Bản 3 × 3 dùng chiều cao của ô vuông để giãn đều hai hàng nút. Thứ tự theo iOS ở từng hướng màn hình. Chế độ tách mô-đun vẫn có thiết lập riêng.

## Cách thử trên iPhone

1. Cài đè gói phù hợp với Rootless hoặc RootHide rồi respring.
2. Mở **Cài đặt → ControllCenter Plus → Điều Chỉnh Bố Cục Connectivity**. Tắt **Tách mô-đun**, bật **Đổi bố cục** và chọn **3 × 2**.
3. Mở Trung tâm điều khiển, thử hàng nút thứ hai, nhấn giữ để mở rộng rồi thu lại. Đổi sang **3 × 3**, kiểm tra chiều cao, vị trí nút và các ô lân cận.
4. Thử xoay ngang, quay lại bố cục cũ và mở lại Cài đặt để kiểm tra lựa chọn đã lưu.

## Kiểm thử

Kết quả trong `Tests/verification-42.txt` bao gồm thử nghiệm trên Linux, phân tích tĩnh, kiểm tra gói và mô phỏng nâng cấp từ bản 41 bằng dữ liệu mẫu. Chưa kiểm tra trên iPhone thật. Dùng `bash Tests/run.sh --host-only` và `bash Tests/sanitize.sh` để chạy lại các thử nghiệm bố cục. Hướng dẫn build trong phần bản 41 vẫn áp dụng cho bản 42.

---

# ControllCenter Plus 1.2.6-41

## Sửa ô Chế độ nguồn điện thấp

Trong IMG_2300.MOV, pin trên thanh trạng thái đã vàng ở đầu video. Thông báo Bật xuất hiện ở nhiều thời điểm, gồm khoảng giây 2, 6, 9 và 12. Video không cho biết iOS đã gọi hàm nào, cũng không có nhật ký của thiết bị. Ghi chú của bản 39 đã nhắc đến biểu hiện tương tự.

Bản 40 chỉ đăng ký `buttonTapped:` trên `CCUILowPowerModuleViewController`. Trên bộ điều khiển dùng `buttonTapped:forEvent:`, cách đăng ký đó bỏ lỡ lần bấm. Bộ thử cũ gọi thẳng phần xử lý, nên không phát hiện trường hợp này. Trong mô phỏng bắt đầu khi pin đang bật, nếu giao diện luôn trả về Tắt trước mỗi lần bấm và lệnh gốc đảo giá trị đó, bốn lần bấm cách nhau 2,5 giây đều cho kết quả Bật. Với bản 41, kết quả trên cùng bộ điều khiển là Tắt → Bật → Tắt → Bật. Đây là một tình huống tái hiện được, chưa xác định được nguyên nhân duy nhất trên máy quay video.

### Cách xử lý

- Giữ đường nhận nút cũ và đón thêm sự kiện có hai tham số sau khi kiểm tra kiểu hàm. Với bộ điều khiển dùng chung, chỉ xử lý khi mô-đun là `CCUILowPowerModule`. Nếu một thao tác đi qua cả hai hàm, chỉ ghi nhận một lần bấm.
- Đối chiếu trạng thái của tiến trình với tín hiệu nguồn của hệ thống. Cập nhật lớp trắng của ô video theo kết quả đọc được. Giữ cơ chế gộp những lần bấm nhanh trong lúc chờ phản hồi.
- Ưu tiên thao tác gốc. Nếu sau khoảng 500 ms ô vẫn đang bật, lần bấm cuối vẫn yêu cầu Tắt và ô còn hợp lệ, bản 41 có thể gửi một yêu cầu Tắt trực tiếp qua `_PMLowPowerMode`. Đây là thay đổi so với bản 40. Lệnh dự phòng chỉ đặt giá trị 0, không tự bật, không giả lập thao tác chạm và không lặp lại nếu bị từ chối.
- Khi đóng bảng, thay ô hoặc tắt tweak, hủy phần việc còn chờ. Lệnh đã gửi cho iOS vẫn có thể hoàn tất. Nếu dịch vụ riêng không có mặt, khác kiểu hàm hoặc từ chối yêu cầu, việc chuyển chế độ phụ thuộc vào xử lý gốc của iOS.
- Giữ nguyên mã gói, đường dẫn, các khóa cài đặt, bố cục, lựa chọn chủ đề và video.

### Cài đặt và kiểm tra trên iPhone

1. Cài đè đúng một gói tương ứng với môi trường Rootless hoặc RootHide rồi respring. Không cần xóa dữ liệu.
2. Bật Chế độ nguồn điện thấp trong Cài đặt → Pin. Mở Trung tâm điều khiển và bấm ô pin **một lần**. Để bảng mở khoảng một giây, sau đó vào lại Cài đặt → Pin và xác nhận công tắc đã tắt.
3. Thử bật lại rồi tắt, sau đó thử bấm nhanh hai lần và ba lần. Kiểm tra khi có video nền và đang ghi màn hình giống trong đoạn quay.
4. Nếu vẫn có lỗi, ghi lại phiên bản iOS, loại jailbreak, tình trạng công tắc trong Cài đặt → Pin và hành vi khi tắt công tắc chính của tweak.

### Kiểm thử và mã nguồn

`Tests/verification-41.txt` chứa kết quả kiểm thử Linux, xác minh gói và SHA-256. Chưa kiểm tra UIKit, dịch vụ nguồn, xung đột tweak hoặc độ trễ trên iPhone thật. Các thử nghiệm cài đè chỉ giải nén trong thư mục tạm với dữ liệu mẫu.

- Chạy `bash Tests/power39.sh` để thử mã xử lý và đăng ký hàm với bộ điều khiển giả lập. Cần Clang, GNU libobjc, libBlocksRuntime và các tiêu đề tương ứng. Dùng `bash Tests/power39.sh --sanitize` nếu có Clang sanitizer runtime.
- Chạy `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh` và `python3 Tests/replay31.py` để kiểm tra mô hình C cùng các video mẫu.
- Dùng `bash Tools/linux-build.sh` trên Debian 13 x86_64 với kết nối mạng để tải các công cụ đã ghim mã kiểm tra và build hai gói. Có thể dùng `bash Tools/build.sh` và `bash Tools/build.sh --roothide` khi đã chuẩn bị sẵn môi trường. Không chạy `Tools/version.py --next` để build lại bản này.

Tài liệu đối chiếu gồm [khai báo bộ điều khiển nút iOS 16](https://github.com/qingralf/iOS16-Runtime-Headers/blob/HEAD/PrivateFrameworks/ControlCenterUIKit.framework/CCUIButtonModuleViewController.h), [bộ điều khiển công tắc](https://github.com/qingralf/iOS16-Runtime-Headers/blob/HEAD/PrivateFrameworks/ControlCenterUIKit.framework/CCUIToggleViewController.h) và [mã dịch vụ nguồn của Apple](https://github.com/apple-oss-distributions/PowerManagement/tree/main/LowPowerMode). Cách triển khai có thể khác giữa các phiên bản iOS.

---

## Lịch sử các phiên bản trước

# ControllCenter Plus 1.2.6-40

## Sửa lỗi bấm nhanh ô Chế độ nguồn điện thấp

Trong mô phỏng bản 39, khi trạng thái hệ thống vẫn báo Tắt ở lần chạm thứ hai, ô pin có thể gửi hai lệnh Bật liên tiếp. Bản 40 chuyển ngay lần bấm đầu cho iOS. Trong thời gian chờ xác nhận, mỗi lần bấm tiếp theo sẽ đảo trạng thái người dùng muốn đạt tới. Sau khi iOS xác nhận, tweak chỉ chuyển thêm một lệnh nếu kết quả hiện tại khác ý định cuối cùng.

Nếu iOS chấp nhận các lệnh và ô vẫn đang mở, bấm hai lần sẽ trở về trạng thái ban đầu, bấm ba lần sẽ đổi trạng thái. Cơ chế này áp dụng cả khi có video nền và khi quay màn hình. Lớp trắng tiếp tục dựa trên trạng thái hệ thống đã xác nhận.

Tweak không ghi trực tiếp chế độ pin và không thêm thao tác chạm giả. Nếu không có thông báo, tweak đọc lại tối đa năm lần trong khoảng 1,82 giây. Khi ô biến mất, bị thay thế, tweak bị tắt, hoặc đã qua giới hạn 2 giây, tweak bỏ ý định còn chờ để tránh đảo trạng thái ngoài ý muốn. Nếu iOS từ chối lệnh, tweak không tự thử lại vô hạn. Một lệnh đã chuyển cho iOS vẫn có thể hoàn tất.

## Cài đặt và kiểm tra trên máy

Cài đè một gói đúng môi trường Rootless hoặc RootHide rồi respring. Giữ lại các video và chủ đề hiện có.

1. Bắt đầu với tiết kiệm pin đang tắt. Bấm nhanh hai lần, giữ bảng mở để iOS xử lý và kiểm tra lại trong Cài đặt → Pin. Kết quả mong đợi là Tắt.
2. Bấm nhanh ba lần từ trạng thái Tắt. Kết quả mong đợi là Bật. Bấm tiếp hai lần từ trạng thái Bật, kết quả mong đợi vẫn là Bật.
3. Thử lại cả khi bật video ô pin, ghi màn hình và bật đồng thời cả hai tính năng. Nếu đóng bảng ngay khi bấm, lệnh còn chờ có thể bị hủy như mô tả trên.

## Kiểm thử

Kết quả chi tiết và SHA-256 của hai gói nằm trong `Tests/verification-40.txt`. Đây là phép thử trên Linux, gồm mã C và Objective-C dùng đối tượng giao diện và phản hồi hệ thống giả lập. Chưa kiểm tra UIKit, độ trễ cảm ứng, nhiệt độ hoặc lượng pin tiêu thụ trên iPhone thật.

- `bash Tests/power39.sh` chạy cả bộ thử cũ và các ca mới trong `Tests/Rapid40.inc`. Cần Clang, GNU libobjc và bộ tiêu đề Objective-C. Mô phỏng 3.072 chuỗi 1–16 lần chạm, tổng cộng 26.112 lần chạm, chia đều bốn cấu hình video và ghi màn hình ban đầu. Một phần các ca thay đổi trạng thái ghi giữa chuỗi. Thử thêm 176 ca bấm đôi với phản hồi trễ từ 1 đến 1.790 mili giây, có hoặc không có thông báo. Kiểm tra từ chối, đóng bảng, thay ô, tắt tweak và bỏ qua phản hồi cũ.
- `bash Tests/billion31.sh` chạy một tỷ ca ở cấp thuật toán, mỗi ca gồm một chuỗi 2–9 lần bấm có xác nhận xen kẽ, kiểm tra kết quả chẵn lẻ, thông báo trùng, video và ghi màn hình. Mô hình này giả định iOS chấp nhận lệnh. Các trường hợp từ chối và giới hạn thời gian được kiểm tra riêng ở bộ thử Objective-C.
- `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh`, `python3 Tests/replay31.py`, `bash Tests/volume32.sh`, `bash Tests/drag31.sh`, `bash Tests/theme36.sh`, `bash Tests/face37.sh`, `bash Tests/tint35.sh` kiểm tra các phần còn lại.
- Hai gói cài đặt đã được kiểm tra cấu trúc, chữ ký và giải nén nâng cấp từ bản 39 với dữ liệu mẫu. Bản 40 thay đổi cách xử lý bấm dồn của bản 39. Các mục phía dưới là lịch sử phiên bản.

---

# ControllCenter Plus 1.2.6-39

## Ô Chế độ nguồn điện thấp

Trong video FullSizeRender.MOV, ô pin có phản hồi khi nhấn nhưng thông báo Bật lặp lại. Tắt trong Cài đặt vẫn có hiệu lực trên máy của bạn. Mô phỏng bản 38 tái hiện được lỗi màu của ô video khi dấu chọn trên nút khác trạng thái hệ thống. Chưa xác định trực tiếp trên máy vì sao bộ điều khiển gửi lệnh Bật nhiều lần.

Bản 39 xử lý trường hợp nút giữ trạng thái cũ. Khi ô xuất hiện, trước khi bấm và sau khi trạng thái nguồn thay đổi, tweak đối chiếu giao diện với chế độ nguồn điện thấp mà iOS báo. Lệnh bấm gốc được gọi đúng một lần. Bản sửa không tự gửi lệnh đổi chế độ pin. Sau khi bấm có một lần kiểm tra lại sau 220 mili giây, không trì hoãn thao tác và không chạy bộ hẹn giờ lặp. Lần kiểm tra cũ bị bỏ qua khi có lần bấm mới hoặc bộ điều khiển đã thay đổi.

Phần đồng bộ dùng bộ điều khiển CCUILowPowerModuleViewController khi iOS cung cấp đúng lớp và phương thức. Nếu bộ điều khiển có hàm thay đổi trạng thái riêng thì tweak chỉ sửa phần hiển thị có thể nhận diện an toàn. Lớp trắng của video đọc trạng thái nguồn trực tiếp và không gắn thêm hành động chạm vào ô pin. Cách đọc này độc lập với chủ đề, trạng thái trợ năng của nút và trạng thái giữ hình âm lượng khi đóng.

## Video và tải xử lý

- Dùng thời điểm trình chiếu để chọn khung hình. Trước đây video 29,97 fps có thể gửi gần 15 khung hình/giây dù giới hạn là 12. Thử với mốc thời gian đều trong 100 giây cho kết quả 12,00 khung hình/giây sau sửa. Số này đo sự lựa chọn khung hình trong mô hình.
- Khi bỏ một khung không cần hiển thị, luồng đọc có thể lấy thêm tối đa một mẫu kế tiếp trong cùng lượt xử lý. Vẫn giữ thời điểm phát, kiểm tra dừng và giới hạn số mẫu chờ.
- Khi bật tiết kiệm pin, giảm ngay tần suất cập nhật của các nguồn đang chạy, kể cả khi vuốt đóng. Khi iOS báo mức nhiệt nghiêm trọng trở lên hoặc người dùng bật Giảm chuyển động, dừng các bộ đọc video đang chạy. Việc mở lại bộ đọc vẫn qua cơ chế phân bổ bình thường.
- Giữ bản sửa loa và phần trăm ở bản 38. Không thay đổi khóa cài đặt, đường dẫn video hay cấu trúc dữ liệu chủ đề.

## Cài đặt và thử lại

Cài đè một gói đúng môi trường Rootless hoặc RootHide rồi respring. Không cần xoá cài đặt cũ.

1. Tắt chế độ nguồn điện thấp trong Cài đặt. Mở Trung tâm điều khiển, bấm ô pin sáu lần cách nhau khoảng một giây. Mong đợi Bật, Tắt, Bật, Tắt, Bật, Tắt. Kiểm tra lại trong Cài đặt → Pin.
2. Lặp lại khi đang ghi màn hình, thử cả khi bật và tắt video riêng của ô pin. Đổi chủ đề, thử ô thường và nhóm 2×3.
3. Bật chế độ nguồn điện thấp từ Cài đặt rồi tắt bằng ô pin. Thử vuốt đóng nửa chừng và mở lại, quan sát nền ô pin cùng biểu tượng và phần trăm âm lượng.
4. Nếu cần so mức tiêu thụ thực tế, giữ cùng độ sáng, nội dung video, trạng thái sạc, thời lượng và nhiệt độ ban đầu khi so hai phiên bản. Các phép thử Linux chưa kiểm chứng được nhiệt độ, tiêu hao pin hay độ trễ cảm ứng trên iPhone.

## Kiểm thử kèm theo

Kết quả nằm ở `Tests/verification-39.txt`. Dùng Linux với trình biên dịch C, Python 3, FFmpeg, Clang và GNU libobjc để chạy lại.

- `bash Tests/billion31.sh` chạy một tỷ trường hợp C. Có 500 triệu lượt thường, 500 triệu lượt mô phỏng quay màn hình. Mỗi lượt kiểm tra logic đồng bộ, các quyết định phát video, chuyển trạng thái, chọn khung và kiểm tra khi tắt video âm lượng. Phản hồi của hệ điều hành được giả lập. Mỗi lượt không tương ứng với một phiên quay thật.
- `bash Tests/power39.sh` dùng mã xử lý Objective-C, đối tượng giao diện giả lập và hàng đợi có thể đảo thứ tự. Kiểm tra chuyển đúng một lần bấm gốc, lệnh được chấp nhận hoặc từ chối, chế độ đã tắt, ô đổi chủ và các kết quả trả muộn.
- `bash Tests/tint35.sh`, `bash Tests/face37.sh` và `bash Tests/theme36.sh` kiểm tra lớp trắng, biểu tượng và thanh trượt.
- `bash Tests/run.sh --host-only` và `bash Tests/sanitize.sh` gồm kiểm tra mốc thời gian, bố cục và các mô hình C. Mô hình nhóm 2×3 ghi cả sai lệch vị trí trước bước bù khe. Kết quả hình học sau bước bù được ghi riêng. Mốc thời gian trong Timing39.h chỉ chứa khoảng cách giữa các khung hình, không lưu hình ảnh hoặc âm thanh.
- `python3 Tests/replay31.py` tạo và giải mã 15 nguồn H.264 thử nghiệm rồi đưa mốc thời gian và mã nhận diện từng khung vào thuật toán phát của tweak.
- `bash Tests/stress.sh 100000000 5` và `bash Tests/stack_stress.sh 100000000 3` kiểm tra thêm chuyển động cụm kết nối và nhóm 2×3.

---

# ControllCenter Plus 1.2.6-38

## Sửa hiển thị âm lượng khi đóng Trung tâm điều khiển

Trong video IMG_2297.MOV, biểu tượng loa theo chủ đề chuyển thoáng qua sang loa trắng và mức hiển thị từ 51% thành 45% lúc đóng. Bản này giữ biểu tượng, phần trăm và lớp trắng của ô âm lượng trong lúc vuốt đóng. Khi hủy thao tác, ô đọc lại mức hiện tại và chủ đề đang chọn. Tweak không đặt lại âm lượng, không cố định mức 51% và không lấy độ sáng làm mức âm lượng.

Khi lớp video cần vẽ lại biểu tượng, tweak ưu tiên hiệu ứng động có trạng thái hợp lệ, tiếp đến là ảnh DIY phù hợp và cuối cùng là biểu tượng hệ thống. Chỉ một nguồn được dùng để vẽ biểu tượng ở mỗi lần cập nhật. Cùng một cơ chế được áp dụng cho các gói làm đẹp. Nếu gói thiếu tài nguyên thì loa hệ thống có thể hiện thay thế. Khi tắt video hoặc mở rộng thanh, phần hiển thị do iOS quản lý vẫn được giữ theo chế độ tương ứng.

## Cài đặt và kiểm tra trên iPhone

Cài đè một gói đúng môi trường Rootless hoặc RootHide rồi respring. Không cần xóa video hay chủ đề đã nhập.

1. Bật video cho âm lượng và độ sáng. Đặt hai mức khác nhau, chẳng hạn 51% và 45%.
2. Mở và đóng chậm, đóng nhanh, sau đó vuốt đóng nửa chừng rồi kéo ngược lại. Quan sát xem loa, chữ số và lớp trắng có cùng giữ mức đến lúc khuất hẳn và cập nhật lại khi mở hay không.
3. Đổi gói làm đẹp khi giữ nguyên mức âm lượng. Thử riêng hiệu ứng động, ảnh DIY, bật cả hai và tắt cả hai. Kiểm tra ở thanh ngang và dọc. Nếu dùng tai nghe, thử thêm lúc chuyển đầu ra.
4. Chỉnh âm lượng sau khi vuốt ngược để kiểm tra thanh cập nhật ngay và độ sáng vẫn độc lập.

## Kiểm thử đi kèm

- Chạy `bash Tests/face37.sh` và `bash Tests/theme36.sh` trên Linux với Clang và GNU libobjc. Hai bài kiểm tra dùng mã Objective-C của tweak với các lớp giả lập. Bản 38 bổ sung tình huống 51% chuyển sang 45%, đổi chủ đề khi đóng, hủy thao tác và tín hiệu lặp giữa hai bên hiển thị âm lượng.
- Chạy `bash Tests/run.sh` và `bash Tests/sanitize.sh` để kiểm tra chuyển trạng thái, gồm cả các lần xử lý trễ sau khi đã mở lại.
- Kết quả lưu trong `Tests/verification-38.txt`. Các bài thử mô phỏng không chạy UIKit thật hay giao tiếp liên tiến trình trên iPhone. Chưa kiểm chứng trực tiếp trên thiết bị hoặc mọi gói bên thứ ba.

---

# ControllCenter Plus 1.2.6-37

## Đồng bộ biểu tượng khi video nền đang chạy

Cài đè đúng một gói dành cho Rootless hoặc RootHide rồi nạp lại SpringBoard. Giữ nguyên lựa chọn video, nhóm 2×3 và chủ đề hiện tại. Vào **Trung Tâm Điều Khiển Không Cần Mount** và bật **Hiệu ứng chủ đề** để dùng gói động. Bật thêm **Biểu tượng chủ đề** nếu có ảnh DIY.

Bản 37 sửa lỗi biểu tượng loa hoặc mặt trời giữ hình cũ khi iOS thay phần hiển thị nhưng mức thanh trượt không thay đổi. Tweak kiểm tra lại nguồn biểu tượng và trạng thái hiện tại, bỏ qua thông báo trễ từ biểu tượng cũ và gộp yêu cầu cập nhật của cùng một thanh. Các thanh vẫn lấy mức từ iOS.

Khi lớp video che biểu tượng, tweak ưu tiên gói động của chủ đề nếu đọc được trạng thái. Nếu mất trạng thái, tweak thử đọc từ thanh trượt. Khi cả hai nguồn đều thiếu, tweak dùng ảnh DIY theo mức hoặc biểu tượng hệ thống. Khi nguồn động hoạt động lại, tweak có thể hiển thị lại hiệu ứng mà không cần kéo thanh. Tweak gỡ ảnh DIY trước khi gắn biểu tượng động. Với ô không cung cấp nguồn hiệu ứng, ảnh DIY hoặc biểu tượng hệ thống sẽ tiếp tục hiển thị.

Lớp trắng trên video vẫn có độ đục 34% khi thu gọn và 22% khi mở rộng. Phần đầu của ô mở rộng vẫn do iOS quản lý.

## Kiểm thử

- Để kiểm tra trên máy, bật Video Volume và Video Brightness. Đặt hai thanh ở khoảng 50%. Giữ nguyên mức khi đổi chủ đề, đổi đầu ra âm thanh hoặc đóng mở Trung tâm điều khiển. Kiểm tra riêng thanh dọc, thanh ngang và nhóm 2×3. Biểu tượng phải theo trạng thái hiện tại mà không cần kéo sang mức khác.
- Chạy `bash Tests/face37.sh` để thử lại lỗi cũ với phương thức cập nhật của lớp video dự phòng. Bài thử giữ mức 50%, thay biểu tượng cùng gói, kiểm tra trường hợp không có thông báo, thông báo trễ, mất và khôi phục trạng thái, chuyển sang ảnh DIY, chuyển sang biểu tượng hệ thống rồi mở rộng và thu gọn. Bốn trường hợp là khung dọc và ngang của hai thanh. Mỗi trường hợp có 100 lần tháo và gắn lại biểu tượng.
- Chạy `bash Tests/theme36.sh` để thử hai thanh hoạt động độc lập, 1.000 lượt đổi trạng thái, 100 lần chuyển chủ đề và 6 mức biểu tượng. Hai bài thử dùng Clang, Python 3, GNU libobjc và đối tượng giả lập. Đặt OBJC_INCLUDE và OBJC_LIB nếu cần.
- Các lệnh build và tên tệp ảnh DIY được ghi trong phần hướng dẫn bản 36 bên dưới. Nhật ký và SHA-256 của hai gói mới nằm trong `Tests/verification-37.txt`.

Các bài thử mô phỏng không dựng hình Core Animation trên iPhone. Hiển thị thực tế phụ thuộc phiên bản iOS, chủ đề và dữ liệu hệ thống cung cấp.

---

# ControllCenter Plus 1.2.6-36

## Âm lượng và Độ sáng khi dùng chủ đề

Cài đè đúng gói Rootless hoặc RootHide rồi nạp lại SpringBoard. Trong **Trung Tâm Điều Khiển Không Cần Mount**, chọn chủ đề và bật **Hiệu ứng chủ đề** cho hiệu ứng động hoặc **Biểu tượng chủ đề** cho ảnh DIY. Có thể bật cả hai. Tweak giữ nguyên tệp, lựa chọn video và tùy chọn cũ.

### Cách hiển thị

- Thanh thu gọn ưu tiên hiệu ứng động của chủ đề. Khi thanh ngang, nhóm 2×3 hoặc lớp video che biểu tượng, tweak có thể dựng lại hiệu ứng từ gói và trạng thái do iOS cung cấp. Tweak giữ biểu tượng gốc trong cây giao diện của iOS.
- Nếu không có hiệu ứng động phù hợp, tweak tìm ảnh PNG của chủ đề theo mức, rồi tìm ảnh chung. Ảnh giữ màu gốc. Khi thiếu tài nguyên hoặc không thể thay an toàn, tweak giữ giao diện hệ thống hoặc dùng biểu tượng loa và mặt trời có sẵn.
- Khi mở rộng, iOS quản lý biểu tượng ở phần đầu. Tweak không thêm một biểu tượng nữa lên thanh. Độ đục phần chỉ mức màu trắng trên video vẫn là 34% khi thu gọn và 22% khi mở rộng.
- Nếu chỉ muốn dùng PNG, tắt **Hiệu ứng chủ đề** và giữ **Biểu tượng chủ đề**. Nhấn làm mới sau khi thay tệp nếu hình chưa đổi.

### Tên ảnh DIY

Có thể dùng một tệp `Volume.png` và một tệp `Brightness.png` trong thư mục `diy` của chủ đề. Tên `音量.png` và `亮度.png` cũng được hỗ trợ. Muốn ảnh đổi theo mức, dùng các tên trong bảng. Tweak tìm thêm các biến thể @2x và @3x, thư mục Assets và Symbols, cùng ảnh DIY trong CCPlusAssets.plist.

| Thanh | Mức hiển thị | Tên tệp |
|---|---|---|
| Âm lượng | 0% | speaker.slash.fill.png |
| Âm lượng | 1–33% | speaker.wave.1.fill.png |
| Âm lượng | 34–66% | speaker.wave.2.fill.png |
| Âm lượng | 67–100% | speaker.wave.3.fill.png |
| Độ sáng | 0–44% | sun.min.fill.png |
| Độ sáng | 45–100% | sun.max.fill.png |

### Kiểm tra trên iPhone

1. Dùng thanh dọc 1×2, thử từng công tắc Video Brightness và Video Volume, rồi bật cả hai. Kéo qua các mốc trong bảng. Kiểm tra phần trăm, chữ, biểu tượng, lớp trắng và nút âm lượng vật lý.
2. Chuyển sang thanh ngang 2×1, đưa vào và đưa ra khỏi nhóm 2×3. Nhấn giữ để mở rộng rồi thu gọn. Kiểm tra không còn biểu tượng chồng nhau.
3. Giữ mức cố định, đổi chủ đề, thay PNG cùng tên, nhấn làm mới, chọn Hệ thống rồi quay lại. Kiểm tra cả khi dùng tai nghe và khi tắt riêng video.
4. Thử chủ đề không có tệp dành cho thanh trượt. Với lớp video dự phòng chỉ đọc được mức âm lượng và không có gói hiệu ứng từ iOS, tweak dùng ảnh DIY hoặc biểu tượng có sẵn.

### Kiểm thử bản phát hành

Hai lệnh dựng gói là `bash Tools/build.sh` và `bash Tools/build.sh --roothide`. Cần bộ biên dịch iOS, SDK và công cụ ký như trong phần hướng dẫn bên dưới.

Các lệnh kiểm thử gồm `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh`, `bash Tests/drag31.sh`, `bash Tests/volume32.sh`, `bash Tests/tint35.sh`, `bash Tests/theme36.sh` và `python3 Tests/verify_release31.py packages/*.deb`. Hai bài thử giao diện trên Linux dùng Clang, GNU libobjc và Python 3. Có thể đặt OBJC_INCLUDE và OBJC_LIB. Nhật ký và mã SHA-256 của hai DEB nằm trong Tests/verification-36.txt.

Mô phỏng dùng đối tượng thay thế cho UIKit và nguồn tài nguyên mẫu. Chưa thử trực tiếp trên iPhone hoặc chủ đề cụ thể của người dùng. Kết quả thực tế còn phụ thuộc vào cấu trúc giao diện riêng của iOS, gói hiệu ứng và tên tệp.

---

# ControllCenter Plus 1.2.6-35

## Lớp trắng trên video nền

Cài đè một gói đúng môi trường Rootless hoặc RootHide rồi nạp lại SpringBoard. Giữ nguyên các lựa chọn video cũ. Không cần bật thêm công tắc.

Bản 35 áp dụng cho 14 ô video. Lớp trắng mờ có độ đục 34% ở ô thu gọn và 22% khi mở rộng. Nền toàn bảng không nhận lớp trắng của nút. Ảnh tĩnh vẫn dùng cách hiển thị cũ.

- Với theme đã có mặt nạ, tweak giữ nguyên mặt nạ đó, tạm ẩn riêng lớp sáng trang trí của nút và tô màu trên video. Tweak gỡ hiệu ứng khi ngừng sử dụng ô.
- Tweak kiểm tra cả các lớp giao diện bao quanh nút. Khi iOS thay một nút đang bật bằng nút khác, nút đã ẩn sẽ không tiếp tục quyết định màu của ô.
- Nếu iOS dùng tên lớp khác, tweak có thể tìm nút chính theo kích thước trong ô thu gọn. Các nút phụ nhỏ, thanh trượt và nút đóng không dùng làm tín hiệu bật của cả ô. Với các nút chỉ mở một hành động như QR, video tiếp tục hiển thị khi iOS không báo trạng thái bật.
- Thanh dọc dùng mức đọc từ hệ thống để tính diện tích trắng riêng trên video. Độ đục gốc của phần tô không còn giới hạn lớp trắng này. Nếu không đọc được mức, tweak trả phần hiển thị cho iOS. Thanh ngang và lớp dự phòng tiếp tục dùng cùng mức 34% và 22%.

## Kiểm tra trên iPhone

1. Dùng cùng một video cho Độ sáng và Volume. Kéo qua 0%, 25%, 50%, 75%, 100% rồi đổi chiều. Thử cả thanh dọc và ngang, nhấn giữ mở rộng và thử nút âm lượng vật lý.
2. Với theme đang dùng, thử khóa xoay, tối, im lặng, nguồn điện thấp, ghi màn hình, Shazam, đèn pin, QR, hẹn giờ và phản chiếu màn hình. Kiểm tra các nút có trạng thái bật và tắt, nhất là khi thu gọn từ giao diện mở rộng.
3. Thử chọn từng hàng Tập trung và từng nút Connectivity trong cả chế độ thường và tách. Thử nhóm 2×3, đổi video thành ảnh, tắt công tắc video rồi mở lại bảng. Kiểm tra chữ, biểu tượng, mức điều chỉnh và màu gốc.
4. Thử đóng bảng giữa chừng rồi kéo trở lại. Kiểm tra không còn lớp sáng cũ. Độ sáng cảm nhận có thể thay đổi theo nội dung video.

## Dựng và kiểm thử

- Dùng `bash Tools/linux-build.sh` hoặc chạy `bash Tools/build.sh` và `bash Tools/build.sh --roothide` với SDK và bộ biên dịch iOS đã cài.
- Các bài kiểm tra mô hình gồm `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh`, `bash Tests/volume32.sh` và `bash Tests/drag31.sh`.
- Chạy `bash Tests/tint35.sh` trên Linux với Clang, GCC, Python 3 và libobjc của GNU. Có thể chỉ định CC_OBJC, OBJC_INCLUDE và OBJC_LIB. Bộ thử biên dịch lại các hàm xử lý màu và thanh kéo trong mã nguồn với các đối tượng UIKit giả lập. Phần chuyển đổi phục vụ trình biên dịch GNU được lưu ở Tests/Tint35/harness.py.
- Chạy `python3 Tests/verify_release31.py packages/*.deb` sau khi dựng hai gói. Nhật ký và SHA-256 được lưu tại Tests/verification-35.txt.

Bản này chưa chạy trên iPhone thật. Mô phỏng không đo được độ mượt, hình ảnh do Core Animation dựng trên máy, thời lượng pin hay tính tương thích với mọi theme và phiên bản iOS.

---

## Lịch sử phát hành

# ControllCenter Plus 1.2.6-34

## Lớp trắng mờ trên video

Khi chọn video cho một trong 14 ô, nút đang bật có lớp trắng mờ theo mẫu Volume. Khi tắt nút, video vẫn chạy nếu ô còn hiển thị và hệ thống cho phép. Các nút chỉ dùng để mở một chức năng như quét QR không có trạng thái bật lâu dài. Chúng sẽ không sáng liên tục. Nền toàn bảng là mục thứ 15 và giữ cách hiển thị cũ.

- Ô thu gọn dùng độ đục 34%. Khi mở rộng, độ đục là 22%. Tông màu thực tế phụ thuộc video, giao diện và độ đục gốc của iOS. Với thanh gốc, tweak chỉ giảm độ đục nếu lớp tô gốc đậm hơn mức này.
- Độ sáng và Volume tô theo giá trị ngang hoặc dọc. Hai thanh dùng chung cách vẽ khi phải dùng lớp dự phòng. Thanh độ sáng không đọc mức âm lượng. Không thêm đường kẻ ở mép vùng tô.
- Trong Connectivity, mỗi nút có trạng thái riêng. Trong danh sách Tập trung, từng hàng dùng trạng thái của chính hàng đó. Đổi trạng thái dùng hiệu ứng mờ dần 0,17 giây nếu máy không bật Giảm chuyển động.
- Khi video bắt đầu hiển thị, ảnh đại diện được gỡ để tránh bóng hình. Ảnh tĩnh đã nhập vẫn dùng cách hiển thị của bản 33. Tắt video hoặc đóng bảng sẽ gỡ các lớp của tweak.
- Nếu iOS không cung cấp trạng thái phù hợp, ô có thể chỉ hiển thị video. Tweak giữ lại mặt nạ có sẵn của giao diện khác.

## Cài đặt và kiểm tra trên iPhone

Cài đè đúng một bản cùng loại với môi trường jailbreak, sau đó nạp lại SpringBoard. Giữ nguyên các lựa chọn cũ. Không cần nhập lại video hay bật thêm công tắc. Trong Cài đặt → ControllCenter Plus → Video Trung Tâm Điều Khiển, chọn một video và bật công tắc của ô cần thử.

1. Chọn cùng clip trên Volume và Độ sáng. Kéo qua 0%, 50%, 100%, thử thanh ngang, thanh dọc và nhấn giữ để mở rộng. Kiểm tra độ trong, chữ, biểu tượng và mức thực tế.
2. Thử Khóa xoay, Chế độ tối, Im lặng, Nguồn điện thấp, Ghi màn hình, Shazam, Đèn pin, QR, Hẹn giờ và Phản chiếu màn hình. Quan sát các trạng thái mà iOS cung cấp cho từng ô. Thử cả nhóm 2×3.
3. Thử từng nút Connectivity ở chế độ gốc và tách ô. Mở Tập trung, chuyển chế độ và cuộn danh sách. Đảm bảo các ô khác không bị sáng theo.
4. Chuyển từ video sang ảnh, tắt riêng từng video, đóng và mở lại bảng. Kiểm tra các lớp gốc và các chủ đề tùy chỉnh.

## Biên dịch và kiểm thử

Chạy `bash Tools/linux-build.sh` để dựng hai gói, hoặc dùng `bash Tools/build.sh` và `bash Tools/build.sh --roothide` với bộ công cụ đã cài. Chạy `bash Tests/run.sh --host-only`, `bash Tests/sanitize.sh`, `bash Tests/volume32.sh`, `bash Tests/drag31.sh` để kiểm tra các mô hình, sau đó chạy `python3 Tests/verify_release31.py packages/*.deb` để kiểm tra cả hai gói.

Xem kết quả và SHA-256 của hai gói tại `Tests/verification-34.txt`. Kiểm thử Linux không chạy UIKit, SpringBoard hoặc MediaRemoteUI. Chưa xác nhận trực tiếp trên iPhone.

---

## Lịch sử phát hành

# ControllCenter Plus 1.2.6-33

Đã bỏ đường trắng trên thanh âm lượng có video ở cả giao diện thu gọn và mở rộng. Bản 32 vẽ thêm một vạch trắng dày 1 điểm với độ đục 82% ngay tại ranh giới mức âm lượng. Bản 33 chỉ tô phần tương ứng với mức âm lượng. Đường ranh giữa vùng tô và vùng chưa tô vẫn cho biết mức hiện tại.

Cài đè một gói đúng với môi trường hiện có, Rootless hoặc RootHide, rồi nạp lại SpringBoard. Không cần đổi thiết lập hay nhập lại video. Để kiểm tra, kéo Volume qua 0%, 25%, 50%, 75% và 100% rồi nhấn giữ để xem thanh mở rộng.

Chạy `bash Tests/volume32.sh` để kiểm tra hình học hiện tại và `python3 Tests/compare_volume33.py /duong/dan/ma-nguon-32` để đối chiếu với mã nguồn 32. Kết quả kiểm tra, giới hạn và mã SHA-256 nằm trong `Tests/verification-33.txt`. Chưa kiểm tra trực tiếp trên iPhone.

---

## Lịch sử phát hành

# ControllCenter Plus 1.2.6-32

Bản thử nghiệm dành cho lỗi Volume bị nhạt màu và có bóng hình khi mở Trung tâm điều khiển. Phát triển từ bản 31, giữ nguyên mã gói, khóa tùy chỉnh và thư viện của người dùng.

## Cài đặt và đối chiếu

1. Cài đè đúng một gói cùng môi trường với bản đang dùng. Chọn Rootless cho iphoneos-arm64 hoặc RootHide cho iphoneos-arm64e. Nạp lại SpringBoard và mở lại Cài đặt. Giữ nguyên các video cũ để dễ đối chiếu.
2. Trong **Cài đặt → ControllCenter Plus → Video Trung Tâm Điều Khiển**, mở **Tuỳ Chỉnh Video** của **Video Volume**. Nhấn ⓘ. Nếu từng chọn lớp dự phòng, hãy thử **Trở về tự động** trước.
3. Mở Trung tâm điều khiển khi nền toàn bảng đang đổi màu. Quan sát tỷ lệ phần trăm, dòng chữ tùy chỉnh và biểu tượng loa. Kéo từ 0% lên 100%, đổi chiều, rồi thử phím cứng. So sánh vạch mức với âm lượng thật.
4. Nhấn giữ Volume để mở rộng, đợi vài giây và thu gọn. Kiểm tra đường nét vật thể chuyển động, đặc biệt khi đi qua vạch mức. Lặp lại khi quay màn hình. Ô mở rộng dùng biểu tượng hệ thống ở đầu bảng.
5. Tắt riêng Video Volume, kiểm tra thanh gốc và các video khác. Thử thêm clip dùng chung với Connectivity, chế độ nguồn điện thấp, thanh ngang và đổi đầu ra âm thanh. Nếu nền bị che ở chế độ tự động, thử **Dùng lớp dự phòng** trong ⓘ. Nếu mức hiển thị không khớp khi đổi đầu ra, chuyển lại chế độ tự động.

## Thay đổi

- Bản 31 có đường hiển thị đặt một lớp video với độ đục 42% lên cả thanh. Lớp nền cũng có thể giữ ảnh đại diện bên dưới video. Trong đoạn phim được gửi, chữ và loa nhạt ở giây 5,08 và có bóng hình trong ô mở rộng ở giây 8,47. Đoạn phim không cho biết chính xác iOS đã chọn đường hiển thị nào.
- Bản 32 đặt độ đục lớp video Volume thành 100%, dùng nền kín và giảm lớp tối xuống 8,5%. Gỡ ảnh đại diện khi bộ phát báo đang hiển thị hoặc đã nhận hai khung hình. Các lần cập nhật bố cục sau đó không gắn lại ảnh đại diện cho tới khi đổi hoặc dừng bộ phát.
- Giữ cách hiển thị gốc khi có thể đặt video phía dưới vạch và biểu tượng. Khi giao diện bị gộp, lớp hiển thị riêng vẽ vạch mức, chữ và biểu tượng loa hệ thống trên video. Lớp này không nhận chạm. Vùng trắng mờ để đọc mức âm lượng vẫn được giữ có chủ đích. Khi thu gọn vùng này có độ đục 34%, khi mở rộng là 22%. Vạch biên mảnh tự ẩn ở hai đầu. Biểu tượng ở lớp dự phòng có thể khác biểu tượng chủ đề hoặc thiết bị âm thanh.
- Khi đọc được giá trị từ thanh gốc, lớp hiển thị riêng bám theo giá trị đó. Khi iOS chỉ cung cấp ô từ tiến trình khác, dùng giá trị âm lượng đầu ra ở chế độ chỉ đọc, gỡ theo dõi khi rời ô và không kích hoạt phiên âm thanh. Nếu không thể đọc giá trị, giữ thanh gốc phía trên video.
- Volume sử dụng clip riêng sẽ ưu tiên tệp đã nhập thay cho bản thu nhỏ khi nhiệt độ và chế độ nguồn điện cho phép. Không đổi nguồn đang phát giữa thao tác kéo. Độ nét phụ thuộc tệp đã nhập và tệp lớn có thể tốn công giải mã hơn. Video dùng chung vẫn có thể dùng bản nhẹ. Các ô khác tiếp tục dùng bộ phân bổ của bản 31.

## Kiểm tra

Chạy **bash Tests/volume32.sh** để kiểm tra hình học, vòng đời của ảnh đại diện và phép trộn màu. Chạy **bash Tools/linux-build.sh** để dựng hai gói và chạy kiểm tra chuẩn. Các phép thử bổ sung ở bản 31 vẫn được giữ. Xem **Tests/verification-32.txt** để kiểm tra mã SHA-256 của hai tệp cài và nhật ký.

Kiểm thử Linux không thực thi giao diện UIKit, MediaRemoteUI hay AVFoundation của iPhone. Cần đối chiếu trên thiết bị để xác nhận hình ảnh thực tế, mức âm lượng, độ trễ, nhiệt độ và mức dùng pin. Không đóng gói video người dùng.

---

## Lịch sử phát hành

# ControllCenter Plus 1.2.6-31

Bản kiểm thử trên thiết bị, phát triển từ 1.2.6-30. Giữ mã gói `com.saoqiang.controllcenter`, lựa chọn của 15 mục video, dữ liệu DIY và thư viện đã nhập. Không kèm video của người dùng.

## Cài và kiểm tra nhanh

1. Chọn đúng **một gói** theo môi trường hiện tại. Rootless dùng `iphoneos-arm64`, RootHide dùng `iphoneos-arm64e`. Có thể cài đè lên bản cũ cùng loại. Gói yêu cầu iOS từ 15, MobileSubstrate, CCSupport và PreferenceLoader. Nạp lại SpringBoard một lần, sau đó mở lại Cài đặt.
2. Mở **Cài đặt → ControllCenter Plus**, bật **Trung Tâm Điều Khiển** và vào **Video Trung Tâm Điều Khiển**. Nếu nâng cấp, hãy để trang này mở khi không ghi màn hình và tắt chế độ nguồn điện thấp. Vòng xoay chỉ xuất hiện khi đang tạo bản nhẹ. Đợi vòng xoay biến mất trước khi thử. Nếu video đã đủ nhẹ, bạn có thể thử ngay.
3. Chọn bốn clip chuyển động dễ phân biệt cho nền, **Video Connectivity**, **Video Brightness** và **Video Volume**. Mở bảng trong 10 giây, lần lượt kéo hai thanh lên rồi xuống và đổi chiều ở hai đầu. Kiểm tra bằng mức sáng màn hình và âm lượng thực tế, đồng thời quan sát các clip. Thử cả thanh ngang, thanh dọc và nhấn giữ để mở rộng.
4. Tắt riêng **Video Volume** trong Cài đặt, mở lại bảng và kiểm tra ba clip kia. Thanh âm lượng vẫn phải điều chỉnh được. Bật lại và thử dùng chung clip với Connectivity. Lặp lại khi ghi màn hình, cả lúc bắt đầu và dừng ghi. Đóng bảng, thử hủy một lần vuốt đóng rồi trở về Home. Kiểm tra không còn lớp nền.
5. Sau khi đóng, mở **Tuỳ Chỉnh Video** của ô cần kiểm tra và nhấn **ⓘ**. Với Connectivity và Brightness, thông tin khung hình cho biết bộ phát đã gửi ít nhất hai khung cho iOS. Không suy ra FPS từ thông tin này. Với Volume, xem đường hiển thị đang dùng. Nếu ô âm lượng bị lớp giao diện khác che, có thể chọn **Dùng lớp dự phòng** trong phần ⓘ của Volume.

## Nguyên nhân và cách sửa

Bản 30 giới hạn ba nguồn video khác nhau khi dùng bình thường, hai khi ghi màn hình và một ở chế độ nguồn điện thấp. Nguồn hết lượt dùng ảnh đại diện, nên trông giống video bị đứng. Volume được ưu tiên và có thể dùng một tiến trình riêng. Việc đổi công tắc trước đây còn yêu cầu làm mới cả các thanh. Chỉ từ mã nguồn chưa thể kết luận nguyên nhân duy nhất khiến thao tác kéo trên một máy cụ thể bị gián đoạn.

Bản 31 xếp lượt theo clip và dùng chung bộ đọc khi các ô cùng tiến trình chọn cùng tệp. Ưu tiên nền, Connectivity, Brightness và Volume. Ghi màn hình điều chỉnh nhịp gửi khung, giữ lượt của nguồn đang chạy. Đổi công tắc video không gắn lại cử chỉ của hai thanh. Việc đóng một ô chỉ giải phóng bộ đọc khi không còn ô nào sử dụng. Mỗi nguồn chỉ chờ tối đa một khung để chuyển sang luồng giao diện.

Khi iOS ngừng nhận khung, xử lý riêng lớp gặp lỗi. Nếu vẫn lỗi ngay sau khi xả bộ đệm, có thể thay riêng lớp đó. Một lần kiểm tra tiến độ sau khi mở, đổi Volume hoặc thay đổi ghi màn hình giúp phát hiện bộ đọc im lặng. Bộ đọc gặp lỗi có thể quay về clip trong thư viện và thử lại tối đa hai lần trên clip đó trong lượt mở thông thường. Khi đóng bảng, các lớp và bộ đọc được gỡ. Không có bộ định thời kiểm tra liên tục ở Home.

## Nhiệt độ, dung lượng và giới hạn

- Chỉ tạo bản nhẹ trong tiến trình Cài đặt, từng tệp một. Dừng khi rời ứng dụng, ghi màn hình, bật chế độ nguồn điện thấp hoặc nhiệt độ quá cao. Không thay thế clip đang phát khi hoàn tất bản nhẹ. Bản nhẹ có thể được áp dụng từ lần mở tiếp theo.
- Tệp phụ `tile-v31.mp4` nằm cạnh `clip.mp4`, cạnh dài tối đa 448 px, cạnh ngắn tối đa 256 px, tối đa 20 khung/giây và 16 MiB mỗi clip. Tệp gốc đã nhập được giữ nguyên. Bỏ qua tác vụ nếu dung lượng trống dưới 128 MiB. Tệp phụ hợp lệ có thể được giữ để tái sử dụng sau khi tắt công tắc.
- Tối đa bốn nguồn cỡ gốc, bao gồm suất dành cho Volume chạy riêng. Các ô khác có thể dùng chung nguồn hoặc phát bản nhẹ. Nếu chưa có bản nhẹ và đã hết lượt, ô phụ có thể hiện ảnh đầu. Khi iOS báo nhiệt độ nghiêm trọng hoặc bật Giảm chuyển động, ưu tiên ảnh tĩnh. Lỗi tệp, giới hạn bộ giải mã và khác biệt giữa các bản iOS vẫn có thể ảnh hưởng kết quả.
- Các kiểm tra bên dưới chạy trên Linux. Chưa chạy UIKit, MediaRemoteUI, AVFoundation hoặc ghi màn hình thật trên iPhone. Chưa đo mức tiêu thụ pin, nhiệt độ và độ trễ chạm. Để so sánh pin, giữ cùng độ sáng, thời lượng mở bảng và clip khi thử có và không có video, sau đó lặp lại cùng điều kiện khi quay.

## Mã nguồn và kiểm thử

Xem `Tests/verification-31.txt` để đối chiếu SHA-256, số liệu và nhật ký. Chạy tại thư mục gốc trên Linux x86_64 với trình biên dịch C, Python 3, FFmpeg có libx264, ffprobe, dpkg-deb và các công cụ dựng bản.

```sh
bash Tools/linux-build.sh
bash Tests/billion31.sh
bash Tests/drag31.sh
python3 Tests/replay31.py
bash Tests/sanitize.sh
bash Tests/video.sh 1000000
python3 Tests/verify_posters.py packages/*.deb
python3 Tests/verify_release31.py packages/*.deb
```

`Tests/billion31.sh` kiểm tra một tỷ cấu hình đầu vào của chính hàm lập kế hoạch phát, chia đều giữa hai trạng thái ghi màn hình. Mỗi lượt kiểm tra thêm việc đảo trạng thái quay và tắt Volume. `Tests/drag31.sh` kiểm tra tính mức kéo, vùng tô và quyết định cấp lượt trong cùng chuỗi sự kiện. `Tests/replay31.py` tạo và giải mã 15 clip H.264 bằng FFmpeg, rồi đưa thời điểm và dấu nhận dạng từng khung qua bộ chọn khung của tweak. Các thử nghiệm này không chạy một tỷ lượt phát video trên phần cứng iPhone.

---

## Lịch sử các bản trước

# ControllCenter Plus 1.2.6-30

Bản dành cho thử nghiệm trên thiết bị. Phát triển từ 1.2.6-29, giữ mã gói com.saoqiang.controllcenter, các khóa tùy chỉnh và thư mục dữ liệu hiện có. Không đóng gói chủ đề cá nhân hay video minh họa của bản 29.

## Thử trên iPhone

1. Chọn đúng **một** gói. Rootless dùng iphoneos-arm64. RootHide dùng iphoneos-arm64e. Cài đè lên bản cũ cùng loại bằng trình quản lý gói, nạp lại SpringBoard một lần rồi mở lại Cài đặt. Gói khai báo iOS từ 15, MobileSubstrate, CCSupport và PreferenceLoader. Các lớp giao diện riêng có thể khác nhau giữa các bản iOS.
2. Bật công tắc tổng và **Video Trung Tâm Điều Khiển**. Tại **Tuỳ Chỉnh Video**, chọn một clip có chuyển động dễ nhận biết. Vuốt mở và đóng chậm, nhanh, ngắt giữa chừng rồi kéo trở lại. Quan sát mép trên, mép dưới và màn hình chính sau khi các nút biến mất. Thử thêm lúc quay màn hình và khi mở rộng Shazam.
3. Sau khi đóng, vào lại **Tuỳ Chỉnh Video** của nền toàn bảng. Nhấn **ⓘ** cạnh **Nhập**. Mốc thời gian tính từ khi tweak bắt đầu xử lý lượt mở đến lần gửi khung hình đầu tiên cho iOS, không đo thời gian hiển thị trên màn hình. Trạng thái gỡ nền ghi nhận việc dọn lớp nền và yêu cầu dừng bộ đọc. Nếu cần đối chiếu hình ảnh, quay màn hình thao tác. Chỉ lưu mã trạng thái gần nhất trong bộ nhớ tạm của hệ thống, không gửi tên video hoặc nội dung ra ngoài.
4. Mở **Trung Tâm Điều Khiển Không Cần Mount** và bật **Biểu tượng chủ đề**. Chọn thư viện của bạn, thử chuyển sang một thư viện khác rồi quay lại. Ghi đè một ảnh PNG giữ nguyên tên, mở lại bảng và chờ vài giây. Với gói .ca, bật **Hiệu ứng chủ đề**. Nút mũi tên vòng tròn ở trang chủ đề và thao tác chạm lại tên đang chọn đều yêu cầu làm mới.
5. Để thử giao diện do tiện ích khác cung cấp, chọn **Hệ thống**, giữ **Biểu tượng chủ đề** bật, thay giao diện rồi mở lại bảng. Khi có thư viện riêng, ảnh phù hợp của thư viện được ưu tiên. Chỉ những yêu cầu ảnh nhận dạng được mới có thể gọi lại nhà cung cấp. Các tiện ích tự vẽ hoặc giữ bộ nhớ đệm riêng có thể không phản ánh thay đổi ngay.

## Những thay đổi chính

- Ảnh nhỏ và thông tin đường phát nền được chuẩn bị trước khi cần ảnh lớn. Nền có hàng đợi riêng. Khi chờ giải mã, lớp nền có thể dùng ảnh đại diện. Khi máy quá nóng hoặc bật Giảm chuyển động, dùng ảnh tĩnh. Không mở bộ đọc video khi bảng đang ẩn.
- Ghi nhận tiến độ đến sớm trong lượt mở. Chặn tín hiệu nhảy từ cuối thao tác đóng về 100% và bỏ qua thông báo cửa sổ cũ. Xử lý xác nhận mở lại sau khi hủy vuốt. Dọn lớp nền kể cả khi cửa sổ mất kết nối ngoài luồng đóng thông thường.
- DIY kiểm tra tên thư viện và thông tin tệp khi mở, sau đó khoảng ba giây một lần khi bảng hiển thị. Xác nhận lại thay đổi sau 180 ms để giảm khả năng đọc phải tệp đang chép. Thư mục thiếu tạm thời vẫn giữ dấu chọn cùng lời giải thích. Hỗ trợ thêm tên biểu tượng gốc trong diy như wifi.png và tên ngắn của mô-đun như CalculatorModule.png. Tệp @2x và @3x được hỗ trợ. Xem Runtime/IconMap.h để tra ánh xạ.
- Các bộ kiểm tra C mới nằm trong Tests/release30.c. Kết quả và SHA-256 của hai bộ cài nằm trong Tests/verification-30.txt. Chạy bash Tools/linux-build.sh để biên dịch và thực hiện kiểm tra tiêu chuẩn. Chạy thêm bash Tests/sanitize.sh và bash Tests/video.sh 1000000 để kiểm tra mô hình.

## Phạm vi đã kiểm tra

Cả hai biến thể đã được biên dịch với SDK iPhoneOS 16.5 và kiểm tra gói trên Linux. Các lượt C sử dụng hàm có trong chính bản biên dịch. Kiểm tra nâng cấp giải nén chồng các gói trên dữ liệu mẫu. Chưa chạy SpringBoard, UIKit hay AVFoundation trên iPhone. Chưa xác nhận tốc độ hiển thị, pin, nhiệt độ, độ trễ thực tế hoặc tương thích với một tiện ích bên ngoài cụ thể. Các mục dưới đây là lịch sử bản cũ, gồm cả hướng dẫn dựng demo 29.

---

# ControllCenter Plus 1.2.6-29

Bản thử nghiệm dựa trên 1.2.6-28. Giữ mã gói com.saoqiang.controllcenter và vị trí lưu dữ liệu cũ. Chọn đúng một gói theo môi trường. Rootless dùng iphoneos-arm64, RootHide dùng iphoneos-arm64e. Chỉ cần nạp lại SpringBoard khi thay phiên bản tweak. Các lựa chọn chủ đề tiếp tục dùng thông báo thay đổi trong Cài đặt.

## Nền và chuyển động

- Khi bắt đầu mở, ưu tiên video nền trước các ô khác. Dùng ảnh đại diện khi chờ khung hình đầu tiên. Khi iOS cung cấp tiến độ, độ đậm nền tăng dần trong 48% đầu của thao tác. Khi thiếu tín hiệu, lớp đã sẵn sàng hiện dần trong 0,09 giây nếu có hoạt ảnh.
- Khi đóng bằng tiến độ thông thường, nền đạt độ trong suốt hoàn toàn ở 13% cuối. Nếu hệ thống báo hủy, nền được phục hồi. Khi bảng biến mất, ẩn lớp nền, hủy hoạt ảnh, gỡ các lớp và dừng đọc. Xử lý thông báo cũ theo từng lần mở. Giảm chuyển động dùng tiến độ gốc và ảnh tĩnh. Khi máy quá nóng cũng dùng ảnh tĩnh.
- Khi đã mở rộng một ô, bỏ các bộ phát của những ô bị che. Điều chỉnh ghép mép nhóm 2×3 theo điểm ảnh, nhận dạng các tên bổ sung của thanh sáng và âm lượng. Đo vùng hiển thị của Shazam sau khi loại lớp ẩn, bổ sung nhận dạng tiêu đề Tập trung và sửa tên Low Power Mode.
- Khi còn ảnh nhưng thiếu clip, thư viện hiển thị tình trạng thiếu video. Rà soát thư mục tạm của các lần nhập và xóa bị gián đoạn. Tự khôi phục thư mục chờ xóa nếu còn được chọn và đủ điều kiện. Chỉ dọn thư mục tạm nhận diện được, đã cũ và không còn được chọn.

## DIY

Bật **Biểu tượng chủ đề** để dùng ảnh hoặc **Hiệu ứng chủ đề** để dùng hiệu ứng. Chọn thư viện mong muốn trong **Không Cần Mount**. Tweak theo dõi thư mục đã chọn, bao gồm ảnh trong diy, AppIcon, Assets và Symbols có tên được ánh xạ, gói .ca và CCPlusAssets.plist. Khi đổi chủ đề, thay ảnh cùng tên hoặc cập nhật hiệu ứng, tweak làm mới bộ nhớ đệm. Việc đọc thông tin tệp chạy trên hàng đợi nền khi mở bảng, khi trang chủ đề quét lại và khoảng ba giây một lần khi bảng mở. Không quét định kỳ ở Home.

Tweak không tự chọn thư mục mới bất kỳ. Cần tài nguyên tương thích trong thư viện đang dùng. Trình thay đổi giao diện bên ngoài có thể tự giữ ảnh đã tải, dùng tên khác hoặc vẽ trực tiếp. Những trường hợp đó cần kiểm tra với chính bộ giao diện trên iPhone. Giới hạn thay thế biểu tượng chung vào các yêu cầu và khung nhìn của Trung tâm điều khiển.

## Kiểm tra và dựng lại demo

Chạy `bash Tools/linux-build.sh` để tạo cả hai gói và chạy các kiểm thử cơ bản. Dùng `bash Tests/sanitize.sh` và `bash Tests/video.sh 1000000` để kiểm tra thêm. Tệp `Tests/verification-29.txt` ghi kết quả kiểm tra máy chủ và các giả định.

Chạy `bash Preview/preview29.sh demo.mp4` trong môi trường có cc, Node.js, @napi-rs/canvas 0.1.100, phông Inter, FFmpeg, ffprobe và Python với NumPy. Demo 60 fps dùng đường cong C trong Common/VideoMotion.h, giao diện mô phỏng, hai bộ hình minh họa và cảnh nền dựng bằng mã. Các chủ đề và phim minh họa không được chép vào thiết bị. Tốc độ khung hình tệp demo không đại diện cho tốc độ giải mã clip thực.

Chưa chạy UIKit, SpringBoard hay phát video trên iPhone. Khi thử thực tế, kiểm tra lần mở đầu sau respring, đổi thư viện, ghi đè PNG cùng tên, hủy thao tác ở gần cuối, mở rộng Shazam, đóng về Home và khóa màn hình. So sánh cả khi quay màn hình và khi dùng Giảm chuyển động.

---

## Lịch sử từ bản 1.2.6-28

Bản thử nghiệm cho iOS 16, phát triển trực tiếp từ 1.2.6-27. Gói giữ mã định danh, thư viện, 15 lựa chọn nền và cấu hình của chủ đề. Video cá nhân và các tệp của Lưu Quang không nằm trong bộ cài hoặc mã nguồn.

## Cài đặt

Chọn đúng một gói. RootHide dùng `iphoneos-arm64e`. Rootless dùng `iphoneos-arm64`. Nâng cấp ngay trên bản cũ, nạp lại SpringBoard một lần rồi mở lại Cài đặt. Khi đã nạp bản mới, các công tắc và lựa chọn video vẫn cập nhật trực tiếp. Nếu cần quay lại, dùng gói 1.2.6-27 cùng loại và giữ nguyên thư mục dữ liệu.

## Hai thay đổi chính

**Shazam khi nhấn giữ.** Bản 27 giới hạn cả cụm logo và chữ theo chiều cao của ô biểu tượng. Bản 28 đo khoảng trống phía trên tiêu đề iOS và căn cả cụm trong vùng giữa, chừa khoảng cho vòng xoay. Với kích thước ước tính từ ảnh, chủ đề Lưu Quang cho khung khoảng 146 × 48 điểm, cách tiêu đề 6 điểm. Kích thước thực tế phụ thuộc cỡ chữ, khung iOS và chủ đề. Bố cục thu gọn được khôi phục khi đóng.

Nếu một lớp của hệ thống cắt quá nhiều nội dung, bản 28 thử hiển thị hình lấy từ chính gói biểu tượng của chủ đề. Hình dự phòng cập nhật theo trạng thái, có thể không thể hiện hết hoạt ảnh của chủ đề. Nếu hình thiếu một phần, tweak giữ cách hiển thị trực tiếp trong vùng an toàn. Tweak không thay đổi tệp của chủ đề, dòng tiêu đề hay lịch sử nhạc.

**Nền Trung tâm điều khiển.** Trong video đầu vào, có thể thấy nền riêng lẻ sau khi các hàng nút biến mất, chẳng hạn từ khoảng 3,31 đến 3,59 giây. Bản 28 theo dõi lớp nội dung và chuyển động của hai ô ở hai vị trí. Nếu chỉ một ô thay đổi, nền vẫn giữ nguyên. Với thao tác đóng đã xác nhận và không còn tương tác, hiệu ứng mờ riêng của nền kéo dài tối đa 0,10 giây. Giá trị này chỉ mô tả hiệu ứng, không phải thời gian đóng đo trên máy.

Bộ phát giữ mốc thời gian khi chỉ một khung bị trễ nhẹ. Nếu xử lý bị ngắt lâu, bộ phát đặt lại mốc để tránh dồn nhiều khung. Khi nền đã khuất, tweak bỏ qua việc gửi hình vào lớp nền. Khi đóng hẳn, bộ đọc dừng và được giải phóng. Giới hạn phát là 3 video riêng biệt khi dùng thường, 2 khi quay và 1 khi tiết kiệm pin. Nếu hệ thống báo nhiệt cao hoặc bật Giảm chuyển động, các vùng chuyển sang ảnh tĩnh. Nền chỉ đọc hình, không kích hoạt phiên âm thanh.

## Kiểm tra trên iPhone

- Mở Shazam bằng cách nhấn giữ khi đang dùng Lưu Quang. Kiểm tra logo, hai dòng chữ và tiêu đề ở cả trạng thái nhận nhạc và dừng. Mở lịch sử, thu nhỏ rồi mở lại.
- Vừa phát nhạc vừa mở và đóng bảng nhanh, chậm, vuốt ngược giữa chừng rồi mở lại. Chú ý bốn mép màn hình, thời điểm các nút biến mất và khả năng nhạc tiếp tục chạy.
- Lặp lại khi quay màn hình. So sánh cùng một video và cùng độ sáng. Có thể tắt riêng nền để đối chiếu. Thử thêm Focus, nhóm 2×3 và Volume dọc, ngang, mở rộng.
- Nếu Volume không hiện, chọn **Video Volume → Tuỳ Chỉnh Video → ⓘ** cạnh **Nhập** để xem trạng thái gần nhất và thử **Dùng lớp dự phòng**. Chọn **Trở về tự động** để huỷ. Trạng thái báo việc gửi khung hình, không chứng minh khung đó đã hiện trên màn hình.

## Phạm vi xác minh

Bộ kiểm tra `Tests/video_motion.c` dùng các hàm C của bản cài. Dữ liệu mô phỏng gồm cặp kịch bản thường và quay màn hình, kích thước tiêu đề, thay đổi tỷ lệ, khung hình trễ, huỷ vuốt và đóng bảng. Mốc thời gian tham chiếu đến từ video đầu vào. Độ mờ từng lớp và độ trễ nhân tạo là giả định để kiểm tra thuật toán. Có thể kiểm tra bố cục với `python3 Tests/verify_recognition.py /duong/dan/LuuQuang`. Cần thư mục chủ đề có sẵn.

Các phép thử trên Linux không chạy UIKit, SpringBoard hay bộ giải mã của iPhone. Chưa có số đo trên máy thật về tốc độ khung hình, độ trễ, nhiệt độ hoặc mức pin. Nhật ký đi kèm ghi rõ dữ liệu đã kiểm tra.

## Xác minh và biên dịch

Chạy `bash Tools/linux-build.sh` để tạo cả hai gói. Nếu đã cài SDK và trình biên dịch, dùng `bash Tools/build.sh` cho Rootless và `bash Tools/build.sh --roothide` cho RootHide. Hai gói được tạo trong `packages/`. Dùng `bash Tests/run.sh`, `bash Tests/sanitize.sh` và `bash Tests/video.sh 1000000000` để lặp lại các bài kiểm tra. Xem kết quả trong `Tests/verification-28.txt`.

Bộ mô phỏng chạy các hàm C chọn nơi phát, xét kích thước, giới hạn phát và chuyển trạng thái. Số trường hợp không tương đương số lần mở Trung tâm điều khiển trên iPhone. Kiểm tra nâng cấp chỉ giải nén trong thư mục tạm. Có thể chạy `python3 Tests/verify_media_upgrade.py old.deb new.deb` với FFmpeg, Python và dpkg-deb. Các mục tiếp theo lưu lịch sử các bản trước.

## Những thay đổi trong bản 27

- Kiểm tra cả kích thước và vị trí khi đặt nền, phủ kín bằng cách giữ tỷ lệ và cắt phần thừa ở mép. Bám tiến trình vuốt và độ mờ của các ô hệ thống. Ngừng lấy mẫu chuyển động khi bảng đã ổn định. Nếu huỷ thao tác đóng, khôi phục độ sáng và tiếp tục những luồng đã tạm ngừng.
- Nạp siêu dữ liệu của nền và Volume trước. Khi kéo mở, cho phép một luồng khởi động sớm. Khi đóng hẳn, dừng các bộ đọc video. Không mở phiên âm thanh cho hình nền.
- Chọn thanh âm lượng đang hiển thị. Ưu tiên vị trí trên nền gốc và dưới phần báo mức. Khi hệ thống chỉ cung cấp một ô thu gọn kín, đặt lớp dự phòng trong suốt một phần lên ô đó. Lớp này có thể làm thay đổi nhẹ sắc độ của hình bên dưới và không chặn thao tác. Không phủ nền dự phòng lên toàn trang mở rộng. Khi hai thanh xuất âm cùng hiện, giữ nguyên điều khiển của hệ thống.
- Tối đa ba nguồn khác nhau khi dùng thường, hai khi quay màn hình, một khi tiết kiệm pin. Ưu tiên nền, sau đó đến ô đang mở rộng hoặc Volume. Dùng chung bộ đọc khi có thể. Nếu hết lượt phát, khi máy báo nhiệt độ nghiêm trọng hoặc khi bật Giảm chuyển động, các vùng bị giới hạn sẽ dùng ảnh tĩnh.

## Bản 25 trên iOS 16

Mở gói đúng với môi trường jailbreak. RootHide dùng gói iphoneos-arm64e, Rootless dùng iphoneos-arm64. Sau khi nâng cấp, nạp lại SpringBoard một lần và mở lại Cài đặt. Các công tắc video dùng thông báo thay đổi, kể cả khi vẫn giữ các lựa chọn cũ. Không cần nhập lại clip còn trong thư viện.

| Phần | Cách xử lý và điểm cần kiểm tra trên máy |
| --- | --- |
| Nền toàn bảng | Khi video đang phát, lớp nền đọc độ mờ của hai ô iOS trên nhịp khung hình sẵn có. Kéo lên rồi huỷ giữa chừng, sau đó đóng hẳn. Kiểm tra nền còn che Cài đặt sau khi mất nút hay không. |
| Volume | Với thanh ngang, video nằm dưới phần biểu diễn mức âm lượng và phía trên nền hệ thống. Thử kéo từ 0 đến 100%, xoay máy và nhấn giữ. Nếu iOS giao thanh cho MediaRemoteUI, tiến trình này chỉ nhận tín hiệu cho phép hiện nền âm lượng. Cần kiểm tra khả năng đọc thư viện trong tiến trình đó. Khi có hai đường âm thanh tách riêng, tweak giữ nguyên các thanh của iOS. |
| Shazam | Khi mở lịch sử, căn biểu tượng cùng hai dòng chữ có sẵn của gói CAML vào đầu bảng. Khi thu gọn, khôi phục bố cục của chủ đề. Thử cả lúc nhận nhạc và khi dừng. Phần này chỉ áp dụng nếu tìm thấy các lớp chữ trong gói của chủ đề. |
| Focus | Chọn một clip trong **Video Focus**. Khi nhấn giữ ô, các hàng iOS nhận diện được dùng chung clip này. Kiểm tra hàng có dòng phụ, chế độ tự đặt tên, cuộn, chọn, nút ba chấm và thu gọn. Không tạo nút mới hoặc đổi tên chế độ. |

Bộ thử máy tính trong `Tests/video_controls.c` dùng các hàm chọn lớp, giới hạn phát và tính khung của bản này. Có 500 kịch bản, chia đều giữa trạng thái thường và đang quay. Nhật ký ở `Tests/verification-25.txt`. Dữ liệu thử gồm thao tác vuốt, huỷ vuốt, kích thước mô phỏng từ gói Shazam của Lưu Quang, hàng Focus và các mức cấp quyền phát Volume. Chưa đo trên thiết bị. Thứ tự các lớp trong từng phiên bản iOS và môi trường chạy MediaRemoteUI có thể khác. Có thể tắt từng nền để đối chiếu.

## Lịch sử trước bản 25

## Bản 24 sửa lỗi SpringBoard khi đọc ảnh nền

Báo cáo iOS 16.0 khớp thư viện RootHide bản 23 tại vị trí 0x49978 trong hàm chuẩn bị ảnh. Lệnh đọc ảnh theo đường dẫn trên hàng đợi nền đi qua UIScreen.mainScreen và gây SIGABRT. Bản 24 dùng ImageIO để giải mã ảnh rồi giao CGImage cho lớp hiển thị trên luồng chính. Hàng đợi nền không cần tra cứu màn hình. Nếu ảnh nhỏ bị thiếu, tweak thử lấy ảnh từ poster. Nếu cả hai đều không đọc được, ô giữ nền hệ thống.

Thư viện và bộ nhập trong Cài đặt cũng dùng ImageIO. Ảnh thu nhỏ giới hạn cạnh dài 360 pixel, ảnh nền 2048 pixel. Giữ định dạng JPEG, đường dẫn và lựa chọn cũ. Tệp PNG của chủ đề được đọc theo đúng tên và tỉ lệ. Không cần nhập lại thư viện khi nâng cấp.

Kiểm tra bằng `python3 Tests/verify_posters.py packages/*.deb`. Có thể thêm `--old` kèm đường dẫn bản RootHide 23 để xác minh mã định danh và vị trí lỗi cũ. Không cần đưa nhật ký cá nhân vào dự án.

Sau khi cài, nạp lại SpringBoard một lần. Thử mở bảng ngay sau khi máy vào màn hình chính, bật và tắt nền, mở thư viện, chọn lại video, khóa rồi mở máy. Nhật ký kiểm tra máy tính nằm ở `Tests/verification-24.txt`. Chưa chạy trên iPhone.

## Thay đổi trong bản 23

- Khi vuốt đóng ở mép dưới, nền được ẩn dần ngay lúc thả tay nếu iOS chưa báo tiến độ. Nếu thao tác bị huỷ, nền hiện lại. Khi cửa sổ biến mất, bộ đọc kiểm tra lại trạng thái ngay trước khi đưa khung hình lên màn hình để dừng nếu thiếu thông báo đóng.
- Với video chậm, bản mới giữ khung cuối theo thời lượng của khung hình. Nếu thiếu thông tin, bộ đọc dùng tốc độ của clip, rồi mới dùng mức dự phòng 30 khung/giây. Bài thử nhịp phát gồm các tốc độ từ 1 đến 30 khung/giây.
- Khi mở hoặc đóng nhóm 2×3, hai lớp màu mờ nằm dưới các hàng và chỉ phủ khe dương nhỏ giữa hai hàng sát nhau. Chúng không nhận chạm, không sửa vị trí hoặc hiệu ứng hệ thống, và không tạo thêm mô-đun. Chỉ đo khi bắt đầu chuyển cảnh có đủ ba hàng, tối đa 0,85 giây mỗi lượt. Tần số yêu cầu là 60 Hz, giảm còn 30 Hz nếu đang quay hoặc tiết kiệm pin. Bỏ qua khi bắt đầu nếu máy quá nóng hoặc bật Giảm chuyển động.
- Lớp màu không tái tạo hình ảnh video giữa các hàng và không xử lý hai hàng đang chồng nhau. Hiệu quả thực tế còn phụ thuộc vào thời điểm iOS cập nhật hình ảnh và thứ tự các lớp trên thiết bị.

## Các sửa đổi được giữ từ bản 22

- Khi mở Trung tâm điều khiển, phần nền chỉ đọc luồng hình. Bộ đọc AVAssetReader tạo khung hình trên hàng đợi riêng và đưa cho AVSampleBufferDisplayLayer. Các ô dùng cùng một mục trong thư viện chia sẻ một bộ đọc. Phần nền không mở phiên âm thanh, gửi lệnh phát nhạc hoặc điều khiển ứng dụng nghe nhạc. Chức năng xem trước riêng trong Cài đặt vẫn dùng trình phát của iOS.
- Khi đóng bảng, lớp nền đi theo tiến độ của iOS nếu hệ thống cung cấp tín hiệu phù hợp. Khi không có tín hiệu đó, bản này dùng chuyển cảnh hệ thống và theo dõi thao tác từ mép dưới nếu có sẵn cử chỉ phù hợp. Nếu không có hoạt ảnh hay điều phối chuyển cảnh thì nền được ẩn ngay khi bắt đầu đóng. Phần huỷ đọc video chạy ngoài luồng giao diện.
- Video lấp đầy khung, giữ tỉ lệ và cắt cân ở hai cạnh khi tỉ lệ khác nhau. Việc cắt ảnh có thể làm mất một phần cảnh. Khung bám theo kích thước thực của mô-đun, kể cả lúc nhấn giữ, xoay màn hình hoặc đổi bo góc. Nhóm 2×3 vẫn gồm ba hàng iOS riêng với hình của chủ đề. Mỗi hàng lấy nền của chính mô-đun đó.
- Độ sáng và âm lượng lấy khung của thanh trượt ở cả trạng thái thu gọn lẫn mở rộng. Lớp nền nằm dưới phần chỉ mức. Bản này khôi phục độ trong suốt khi gỡ nền và không thay thao tác kéo. Nếu có nhiều đầu ra âm thanh hoặc iOS không cung cấp thanh phù hợp thì phần mở rộng ưu tiên giữ giao diện gốc.
- Với Khóa xoay, phần video giữ biểu tượng và trạng thái chọn gốc. Khi iOS cung cấp lớp trắng riêng gần bằng ô, nền lấy khung và góc của lớp trắng khi bật, rồi trở về khung cũ khi tắt. Các hàng trong nhóm 2×3 vẫn theo cách tô sáng của nhóm. Với Focus, nếu danh sách mở rộng không có khung nền riêng thì ẩn hình thu nhỏ cũ để tránh hình thừa góc trên.

## Kiểm tra trên iPhone

Nên dùng cùng một mục video đã nhập cho nền toàn bảng và vài mô-đun. Thử tiếp bằng các mục khác nhau để thấy giới hạn khi quay màn hình.

| Thao tác | Kết quả cần kiểm tra |
| --- | --- |
| Nghe nhạc, mở bảng, kéo về nửa chừng, huỷ rồi đóng hẳn | Nhạc tiếp tục, không còn nền che màn hình chính. Thử thêm khi đang ghi màn hình. |
| Nhấn giữ Connectivity, Đèn pin, Hẹn giờ, Shazam và Focus | Ô mở rộng không giữ lại mảnh hình nhỏ ở góc trái. |
| Đổi các khung 1×1, 2×1, 2×3, 4×1, 1×3 và 3×1 khi bố cục hỗ trợ | Kiểm tra cạnh và các góc ở cả chế độ mặc định lẫn bo tròn. Bản này không ép các mô-đun sang kích thước hệ thống không hỗ trợ. |
| Thử độ sáng và âm lượng 1×2, 2×1, mở dọc rồi ngang | Kéo qua các mức 0%, 50%, 100%. Biểu tượng và mức hiển thị phải theo thao tác. |
| Bật tắt Khoá xoay rồi tắt video từng vùng và đổi lại chủ đề | Biểu tượng và viền trở về hình thức cũ. |
| Khoá máy, mở lại, chuyển chế độ tiết kiệm pin và quay màn hình | Kiểm tra nền dừng khi ẩn và tiếp tục theo giới hạn bên dưới. |

## Cài bản phù hợp

- Với iPhone dùng RootHide, chọn duy nhất gói RootHide (iphoneos-arm64e). Với môi trường Rootless thông thường, chọn gói Rootless (iphoneos-arm64). Cả hai gói có cùng mã định danh và cùng phiên bản.
- Gói khai báo iOS từ 15.0, mobilesubstrate, CCSupport và PreferenceLoader. Trình quản lý gói có thể yêu cầu respring một lần để nạp thư viện mới. Các thay đổi công tắc sau đó được thiết kế để áp dụng trực tiếp.
- Hãy thử một nền toàn bảng trước. Mở bảng từ màn hình chính, kéo một phần rồi huỷ, mở hết, vuốt đóng và đảo chiều giữa chừng. Thử lại trong khi ghi màn hình. Kiểm tra phản hồi chạm, nhấn giữ, chỉnh độ sáng và âm lượng, sau đó khoá máy và mở lại.
- Để so sánh, tắt công tắc của từng vùng. Thao tác này giữ nguyên lựa chọn ảnh và video đã nhập.

## Thay đổi khi vuốt

Khi bắt đầu mở, nền dùng ảnh đầu clip đã chuẩn bị. Sau khi bảng mở hẳn, các trình phát mới khởi động lần lượt. Khoảng cách tối thiểu giữa hai lượt khởi tạo được đặt ở khoảng 16,7 ms khi dùng bình thường và 33,3 ms khi đang ghi hoặc truyền màn hình. Đây là khoảng cách lên lịch, không phải kết quả đo tốc độ khung hình. Khi có điều phối chuyển cảnh của iOS, nền toàn bảng đi theo chuyển cảnh này. Nếu ảnh xuất hiện muộn, lớp nền hiện dần trong khoảng 0,12 giây khi không bật Giảm chuyển động.

Khi vuốt đóng, các lớp đang phát được giữ đến cuối chuyển cảnh để người dùng có thể đảo hướng. Bảng đóng hẳn, cửa sổ bị ẩn hoặc thông báo khoá máy sẽ dừng hàng đợi phát. Mỗi lần đổi giai đoạn sẽ loại lệnh cũ đến muộn. Việc kiểm tra lại cài đặt dự phòng sau 15 giây chạy trên luồng nền. Lệnh đổi cài đặt mới hơn được ưu tiên.

## Phạm vi kiểm thử bản 23

Bài thử trên Linux chạy trực tiếp các hàm C quản lý chuyển cảnh của bản này. Có 750.000.000 chuỗi với cờ quay màn hình tắt và 750.000.000 chuỗi với cờ này bật. Từng cặp dùng chung dữ liệu cử chỉ. Bài kiểm tra khác chạy 1,5 tỷ quyết định phát hoặc ẩn và kiểm tra đủ 32.768 tổ hợp bật tắt của 15 vùng trong 32 trạng thái môi trường.

Bài thử hình học chạy 1,5 tỷ lượt trên hàm C tính bán kính, mặt nạ góc, so kích thước, nhịp phát và độ mờ. Bài này không vẽ màn hình. Bài kiểm tra bổ sung dùng 1.187 mốc thời gian có sẵn trong dự án và hai nhịp 60/120 Hz. Trong 57.312 chuỗi, bài này kiểm tra việc đổi chế độ ghi màn hình, tiết kiệm pin, Giảm chuyển động, cảnh báo nhiệt và đảo chiều khi đang mở. Mô hình dùng đồng hồ giả lập. Chưa chạy SpringBoard, trình giải mã hay ghi màn hình trên iPhone. Với ba hàng 2×3 cùng nhịp thu phóng, mô hình khớp các mối nối. Khi bài thử cố tình cho từng hàng chạy lệch nhịp, vẫn có thể xuất hiện khe hoặc phần chồng lấn. Cần kiểm tra trên máy có chủ đề và các tweak bạn đang dùng.

## Dùng thử sau khi cài

1. Bật công tắc tổng Trung Tâm Điều Khiển. Mở **Video Trung Tâm Điều Khiển**.
2. Bật công tắc của vùng muốn thay nền, rồi nhấn **Tuỳ Chỉnh Video**. Mỗi công tắc hoạt động độc lập. Công tắc đầu ở trang này chỉ điều khiển nền toàn bảng.
3. Chọn **Nhập** để mở trình chọn ảnh và video của iOS. Chọn một hoặc nhiều tệp. Tệp đầu tiên nhập thành công được chọn tự động nếu bạn còn ở trang đó. **Dừng** ngắt các lượt nhập còn lại.
4. Chạm một ảnh thu nhỏ để đổi lựa chọn. Dấu tích màu xanh đánh dấu tệp đang áp dụng. Ba nút **Xem trước**, **Đổi tên**, **Xóa** tác động lên lựa chọn đó. Nếu chỉ muốn ẩn nền ở một ô, hãy tắt công tắc của ô đó.
5. Thư viện dùng chung giữa 15 vùng. Đổi tên tệp giữ nguyên các lựa chọn. Khi xoá bản nhập, hộp thoại liệt kê các vùng sẽ mất lựa chọn. Ảnh và video gốc trong Ảnh được giữ nguyên.

| Vùng | Chức năng |
| --- | --- |
| 1 | Nền toàn bảng |
| 2–5 | Connectivity, Brightness, Volume, Focus |
| 6–9 | Orientation Lock, Dark Mode, Silent Mode, Low Power Mode (Nguồn điện thấp) |
| 10–11 | Screen Recording, Shazam (Nhận dạng nhạc) |
| 12–15 | Đèn Pin, QR, Hẹn Giờ, Screen Mirroring |

Tắt tất cả theo mặc định. Tính năng chỉ tạo lớp hiển thị cho ô hiện có. Những mô-đun chưa được iOS nạp sẽ không xuất hiện chỉ vì bật công tắc video nền. Bộ chọn và các lựa chọn 2×3 của bản 19 được giữ nguyên.

## Lưu trữ và hiệu năng

- Tệp nằm trong `/var/mobile/Library/Application Support/ControllCenter Plus/Backgrounds`. Cả hai bản dùng chung đường dẫn này. Thư mục chủ đề giữ nguyên. Mỗi mục có mã UUID riêng. Ảnh lưu dạng JPEG. Video xuất MP4 ở tối đa 30 khung hình/giây, cạnh dài tối đa 1280 pixel và cạnh ngắn tối đa 720 pixel. Bản nhập bỏ âm thanh, giữ chiều hiển thị và có ảnh đầu clip. Trình chọn nhận cả ảnh tĩnh lẫn video. Ảnh động được lấy một khung.
- Khi bảng hiển thị, các vùng cùng dùng một clip có thể dùng chung trình phát. Ngân sách mặc định là 3 clip khác nhau, 2 khi màn hình đang được ghi hoặc truyền, 1 khi tiết kiệm pin. Ưu tiên nền toàn bảng, sau đó là mô-đun đang mở rộng hoặc thanh âm lượng khi bảng thu gọn, tiếp theo là các vùng còn lại. Các hàng Focus cùng dùng một bộ đọc. Khi thanh âm lượng chạy trong tiến trình riêng, bộ đọc ở đó được tính riêng. Các vùng ngoài giới hạn dùng ảnh đầu clip. Nếu máy báo nhiệt độ nghiêm trọng hoặc người dùng bật Giảm chuyển động, các vùng hiện ảnh tĩnh.
- Khi tệp gặp sự cố phát, vùng có thể dùng lại ảnh đầu clip. Đóng bảng sẽ gỡ lớp phát và giải phóng các hàng đợi. Ảnh thu nhỏ được lưu đệm. Tải và chuyển mã trong Cài đặt có thể mất thời gian, đặc biệt với tệp dài hoặc tệp trên iCloud.
- Cần kiểm tra thực tế trên iOS 16.0 vì các lớp hiển thị của iOS và tweak khác có thể che nền. Hãy thử riêng từng công tắc, các ô trong nhóm 2×3, thao tác kéo thanh trượt, xoay màn hình, nhấn giữ, khoá máy, mở lại và ghi màn hình. Máy chạy thử tự động chưa đo FPS, độ trễ, nhiệt độ, pin hay hành vi thực tế của PHPicker, UIKit, AVAssetReader và AVSampleBufferDisplayLayer.

## Kiểm tra và biên dịch

Nhật ký kiểm thử bản 23 ở `Tests/verification-23.txt`. Nhật ký bản 22 ở `Tests/verification-22.txt`. Nhật ký của bản xem trước ở `Tests/verification-20.txt`. Bài 1,5 tỷ lượt kiểm tra từng quyết định phát, chia sẻ, hiện ảnh tĩnh hay ẩn nền của hàm C dùng trong tweak. Bài khác kiểm tra mọi tổ hợp bật tắt của 15 vùng với 32 trạng thái môi trường. Không dùng kết quả này để suy ra tốc độ khung hình thực tế.

```sh
bash Tests/video.sh 1500000000
bash Tests/stack_stress.sh 1000000000 8
bash Tests/stress.sh 1000000000 8
bash Tests/run.sh --host-only
bash Tests/sanitize.sh
bash Tools/linux-build.sh
```

Để dựng lại demo 48 giây của bản 20 và bộ nền mẫu, cần Node.js, @napi-rs/canvas, Python 3, trình biên dịch C, FFmpeg với libx264, phông Inter và thư mục chủ đề Lưu Quang có Bundle và Assets. Tệp gốc của chủ đề nằm ngoài mã nguồn. Trong video, cách thể hiện trình chọn Ảnh, màn hình xem trước và Control Center là mô phỏng bằng Canvas.

```sh
bash Preview/video.sh /path/to/LuuQuang demo.mp4 samples
```

## Tài liệu bản trước

Các mục dưới đây mô tả bản 19 và những bản cũ hơn. Các ghi chú kiểm thử bên dưới thuộc đúng phiên bản được ghi trong từng mục.

# ControllCenter Plus 1.2.6-19

Bản cài thử cho RootHide và Rootless, phát triển từ mã nguồn phát hành 1.2.6-18. Cả hai gói dùng chung mã nguồn. Trên iPhone dùng RootHide, chỉ cài gói có đuôi `RootHide.deb`.

## Dùng nhóm 2×3

1. Cài đè bằng đúng gói cho môi trường đang dùng. Trình quản lý gói có thể yêu cầu nạp lại SpringBoard một lần để nhận mã mới.
2. Giữ nguyên chủ đề trong **Trung Tâm Điều Khiển Không Cần Mount** và bật công tắc tổng **Trung Tâm Điều Khiển**.
3. Vào **Trung Tâm Điều Khiển 2x3**, bật bố cục và chọn ba mô-đun. Mỗi hàng dùng nút gốc của iOS. Không cần bật 2×1 riêng cho từng nút. Chọn một nút đã có trong nhóm sẽ đổi chỗ hai hàng.
4. Mở Trung tâm điều khiển. Đổi nút, tắt hoặc bật lại 2×3 ngay trong Cài đặt, không cần respring giữa các lần đổi. Nếu một nút đang mở rộng, thu nút đó lại để iOS xếp lại lưới.
5. Nếu thiếu nút, xem thông báo dưới danh sách ba hàng. Có thể thêm nút trong **Cài đặt → Trung tâm điều khiển** nếu iOS yêu cầu. Tắt 2×3 để trở lại cách sắp xếp bình thường.

## Bản 19 sửa chuyển động của nhóm 2×3

Trong video bản 18, nhóm bên trái gồm Khóa xoay, Chế độ im lặng và Ghi màn hình. Khi bảng đứng yên, ba nút nằm trong cùng khung. Khi vuốt, lớp nền gắn trên bảng đứng lại trong lúc iOS thu phóng và làm mờ từng hàng.

| Mốc trong video 9 giây | Dấu hiệu trên bản 18 |
| --- | --- |
| 0,57–0,75 giây và khoảng 3,11 giây | Khi đóng, phần đáy khung tối còn phủ xuống đầu ô nhạc. |
| Khoảng 1,71 giây và 8,17–8,20 giây | Khi mở, khung tối hiện riêng trước các nút. |
| 4,32–4,47 giây và khoảng 6,40 giây | Hai khe ngang và phần rìa tối lộ rõ khi các hàng đang thu phóng. |

- Mỗi hàng nhận một lớp nền mỏng gắn bên trong phần nội dung gốc, phía sau nút. Nền đi theo vị trí, độ mờ và kích thước của hàng. Nếu thiếu lớp nội dung, tweak tìm lớp chuyển động của chính hàng đó. Nếu không nhận diện được đủ ba hàng an toàn, nền phụ được bỏ qua.
- Khi cả ba lớp chuyển động cùng hỗ trợ, các hàng dùng chung tâm thu phóng. Tweak bù lại vị trí ngay khi đổi tâm để giữ nguyên khung lúc đứng yên. Nếu hệ thống đặt lại tâm hoặc một lớp đã có tùy chỉnh khác, tweak nhường phần này cho iOS. Khi đổi nút, tắt 2×3 hoặc mở rộng một nút của nhóm, tweak gỡ các thay đổi liên quan. Khi thu lại, nó kiểm tra bố cục một lần nữa.
- Khi kéo bảng xuống mà cả ba hàng còn đúng vị trí và cấu trúc, tweak bỏ qua bước duyệt lại các lớp hiển thị. Phần sửa 2×3 không cài thêm bộ hẹn giờ, vòng lặp theo khung hình hoặc thao tác đọc tệp chủ đề khi vuốt.
- Ba nút, vùng chạm, hình của chủ đề và phần nền sáng có viền trắng khi chọn vẫn dùng cơ chế bản 18. Cấu hình 2×1 riêng được giữ nguyên. Chỉ bật 2×3 và chọn ba nút là đủ khi công tắc tổng đang bật.

## Giới hạn tương thích

Mỗi hàng có hai cột và cao một ô. Bản này ghép các nút Apple 1×1, 2×1 và các nút có chế độ gọn mà tweak nhận diện được. Âm lượng và Độ sáng có thể nằm ngang trong nhóm mà vẫn giữ thiết lập ngoài nhóm. Cụm Kết nối và trình phát nhạc lớn giữ bố cục riêng. Nếu một nút có kích thước động quá lớn, vùng ghép bị chồng hoặc thiết bị thiếu nút, tweak ưu tiên lưới gốc. Khi giao diện riêng của iOS không cung cấp đủ thông tin để ghép nền, ba hàng có thể còn khoảng cách.

Các thiết bị và phiên bản iOS có danh sách mô-đun khác nhau. Có tên trong thư mục hệ thống chưa đảm bảo iOS cho nạp trên máy đó. Chủ đề chỉ thay được tài nguyên mà chủ đề có cung cấp và bộ nạp nhận diện được. Cần thử từng mô-đun trên thiết bị để xác nhận thao tác, nhấn giữ và hiển thị.

## Chủ đề

Gói `com.saoqiang.controllcenter` có mô tả **Làm Đẹp**. Không khai báo Conflicts hay Replaces. Mã đọc chủ đề, tên miền tùy chọn và ba icon trong Cài đặt giữ nguyên từ bản 18.

| Môi trường | Kiến trúc gói | Thư mục chủ đề |
| --- | --- | --- |
| RootHide | `iphoneos-arm64e` | `Library/Application Support/ControllCenter Plus` trong gốc RootHide hiện tại, tra bằng `jbroot()` |
| Rootless | `iphoneos-arm64` | `/var/jb/Library/Application Support/ControllCenter Plus` |

Mỗi chủ đề nằm trong một thư mục riêng. Tweak vẫn tra `CCPlus` khi không thấy tên chủ đề trong thư mục mới. Không cần sửa tên thư mục jailbreak. Tệp của Lưu Quang chỉ được dùng để đối chiếu bản nâng cấp, không nằm trong hai gói.

## Những bước nên thử trên iPhone

| Tình huống | Kết quả cần kiểm tra |
| --- | --- |
| Kéo xuống, vuốt lên liên tiếp và dừng giữa chừng, cả khi ghi màn hình và khi dùng thường | Kiểm tra khung tối có xuất hiện trước nút, vướng xuống ô nhạc hoặc bị tách hàng không. |
| Chọn Khóa xoay, Chế độ im lặng và Ghi màn hình | Ba nút đúng chủ đề, mỗi nút xuất hiện một lần. Thử chạm và nhấn giữ. |
| Bật cả ba nút liên tiếp | Ba vùng sáng tách nhau. Không có góc trắng dính vào hàng bên cạnh. |
| Đổi hàng 2 sang Nhận dạng nhạc, đổi về Chế độ im lặng, rồi đổi hàng 3 sang Nhận dạng nhạc | Nền tối nối liền cả ba hàng ngay lần kéo xuống đầu tiên. Hai hàng còn lại không bo góc ở đường nối. |
| Đổi hai hàng, xoay ngang, thu và mở bảng, tắt 2×3 | Nút ra khỏi nhóm nhận lại góc gốc. Thứ tự hệ thống và các thiết lập 2×1 trước đó được giữ lại. |
| Quay màn hình và thử lại cùng chuỗi thao tác | Đối chiếu phản hồi, hình ảnh, thời gian chờ và độ nóng với khi tắt 2×3 ở cùng độ sáng. |

## Kiểm tra trên máy tính

| Phạm vi | Kết quả |
| --- | --- |
| Chuyển động bản 19 | 500 lượt, gồm 250 lượt ở nhịp 60 hoặc 120 Hz và 250 lượt lấy mẫu ở 30 Hz như video. Kiểm tra 270.500 mẫu trong chuỗi bốn lần đóng và mở lại, 100 lần đảo chiều giữa chừng và 1.500 phép đổi hàng. |
| Định danh và bố cục | 10.000 mã Apple giả lập, 19.656 hoán vị ba hàng từ 28 tên sẵn có, mỗi thứ tự thử ở hai vị trí. 31.302 phép kiểm tra khung đã dùng và vùng sáng. |
| Đổi nhanh | 100.000 lượt chỉnh hàng, 100.000 chuỗi yêu cầu và 5.764.801 chuỗi tám thao tác gồm bật, tắt, thử lại, thu nút, mở bảng, hoàn tất và mở khi đang áp dụng. |
| Nhóm 2×3 | 1.000.000.000 lượt kiểm tra mô hình C. 500.000.000 cặp đầu vào được thử ở nhịp 60 và 120 Hz. Có 131.870.260 lượt ghép, 562.525.000 lượt tắt và 305.604.740 lượt giữ lưới gốc theo điều kiện đầu vào. Mã kiểm tra `4975e87ac46dfa83`. |
| Kết nối | Bài riêng chạy 1.000.000.000 lượt với 500.010.508 lượt bật cờ mô phỏng quay và 499.989.492 lượt thường. Mã kiểm tra `75a8c51ecdeabef0`. |
| Biên dịch và kiểm tra | Phân tích tĩnh 11 tệp Objective-C. Tám bài C chạy với AddressSanitizer và UndefinedBehaviorSanitizer, tắt dò rò rỉ. Kiểm tra chữ ký và hai kiến trúc arm64, arm64e của thư viện và phần Cài đặt trên từng gói. |
| Bảo toàn dữ liệu | Giải nén đè bản 18 và lặp lại trong thư mục tạm. Cả hai gói giữ nguyên 239 tệp của bản sao Lưu Quang, ba icon Cài đặt và cấu hình mẫu. Thử riêng với 38 tệp giả lập ở hai đường dẫn. |

Bài `Tests/stack_motion.c` dùng các mốc gần đúng từ video và tính chuyển động trung gian bằng mô hình. Khi ba hàng thu phóng đồng bộ quanh tâm chung, hai mối nối khớp nhau. Trong bài cố tình cho từng hàng chạy lệch pha, độ lệch trung bình giảm từ 27,55 xuống 4,71 pixel mô phỏng. 162.532 trên 207.600 mối nối đang chuyển động vẫn lệch trên một pixel với bộ đầu vào này. Đây là phép thử biên. Kết quả không dự báo số lần thấy khe trên máy thật. Khi iOS dùng hiệu ứng khác nhau giữa các hàng, vẫn có thể còn khe hoặc chồng nhẹ trong lúc vuốt.

Các lượt giữ lưới gốc bao gồm trường hợp chủ động tạo dữ liệu thiếu, trùng, sai kích cỡ và chồng lấn. Nhịp lấy mẫu và cờ quay là đầu vào của mô hình. Chưa chạy mã UIKit trên iPhone, chưa đo FPS, độ trễ, pin hoặc nhiệt độ khi ghi hình thật. Xem nhật ký trong `Tests/verification-19.txt`, `Tests/stack-results.txt` và `Tests/stress-results.txt`.

## Biên dịch lại

Trên Linux x86_64, lệnh sau chuẩn bị công cụ và SDK, kiểm tra mã băm rồi tạo cả hai gói trong `packages`.

```sh
bash Tools/linux-build.sh
```

Để chạy riêng các bài thử logic, dùng các lệnh sau.

```sh
bash Tests/run.sh --host-only
bash Tests/sanitize.sh
bash Tests/stack_stress.sh 1000000000 8
bash Tests/stress.sh 1000000000 8
```

Thư mục `Preview` giữ mã dựng video Lưu Quang đã duyệt ở bản 17 để tham khảo. Phần này không được đóng vào DEB và chưa mô phỏng các thay đổi của bản 18 và 19. Các ghi chú lịch sử bên dưới có thể mô tả bố cục cũ.

## Ghi chú từ các bản trước

Các phép đo và hướng dẫn bên dưới thuộc các tính năng đã có từ những phiên bản trước. Khi kiểm tra bản 17, ưu tiên các kết quả ở phần trên.

## Thay đổi ở sáu ô Kết nối

Trong IMG_2217.MOV, từ giây 1 đến trước giây 7 có khoảng 60 khung hình mỗi giây. Từ giây 20 đến trước giây 21 chỉ có 36 khung hình. Khoảng cách lớn nhất giữa hai mốc hình là 65 ms. Video không ghi mốc đặt ngón tay lên màn hình nên không thể đo trực tiếp độ trễ cảm ứng hoặc tách riêng chi phí của trình ghi.

- Bỏ thời hạn 3 giây từng xóa toàn bộ ảnh biểu tượng. Các ô còn lại có thể dùng lại ảnh khi nút, kích thước, trạng thái, dòng mô tả và cấu hình còn khớp. Mỗi ô có tối đa hai cặp ảnh để hai kích thước không loại bỏ nhau. Nếu phải chụp biểu tượng của ô vừa nhấn, dùng hình hiện tại.
- Chuẩn bị tối đa một ảnh chủ đề mỗi nhịp rảnh, cả khi quay và không quay. Chỉ chạy khi có ảnh thiếu và còn ít nhất 7 ms khi quay hoặc 5 ms khi không quay. Ngừng khi có thao tác trên nhóm, khi không còn hiển thị hoặc hết 0,9 giây. Khi iOS báo nhiệt độ ở mức nghiêm trọng trở lên, bỏ qua bước chuẩn bị.
- Dùng lại lớp hiển thị và nhãn tạm theo từng nút. Gỡ hoạt ảnh cũ trước lần dùng tiếp, giữ riêng nút thật của iOS. Dọn bộ nhớ đệm khi đóng Trung tâm điều khiển, đổi tùy chọn hoặc nhận cảnh báo thiếu bộ nhớ.
- Giữ thời lượng mở 26/60 giây và thu 21/60 giây. Khi quay, ở màn hình 60 Hz, khi bật Nguồn điện thấp hoặc khi máy nóng ở mức nghiêm trọng, gửi một mẫu tại mỗi mốc 1/60 giây của đường chuyển động. Ở màn hình nhanh hơn trong điều kiện bình thường, giữ thêm các mẫu trung gian. Core Animation nội suy theo nhịp hiển thị của iOS.

## Kiểm tra bản 1.2.6-13

| Phép thử | Kết quả trên máy tính |
| --- | --- |
| `Tests/stress.c` | 1.000.000.000 ca logic, 500.010.508 ca đặt cờ quay, 499.989.492 ca tắt cờ quay, 387.501.943 ca đảo chiều giữa chừng |
| `Tests/recording.c` | 1.187 mốc thời gian thật trong video, 28.224 chuyển cảnh mô phỏng từ nhiều điểm bắt đầu, 657.768 mẫu kiểm tra |
| `Tests/playback.c` | Trong 6 lần mở và 6 lần thu có chủ đề, số giá trị gửi cho các đường chuyển động giảm từ 5.389 xuống 3.031 khi quay hoặc ở 60 Hz, giảm 43,8% |
| `Tests/verify_package.py` | Kiểm tra phiên bản, vị trí cài, thư viện nạp, cấu hình, tài nguyên và chữ ký SHA-256 của bốn phần mã trong từng DEB |

Có thể chạy lại bài thử dài bằng `bash Tests/stress.sh 1000000000 8`. Tệp `Tests/stress-results.txt` lưu kết quả từng phần và mã SHA-256 của các tệp tham gia phép thử. Mỗi ca lấy mẫu các hàm xử lý cử chỉ, thời điểm, vị trí và trạng thái. Các phép thử này không chạy UIKit, SpringBoard hay bộ ghi màn hình. Mức giảm số giá trị chuyển động không tương ứng trực tiếp với phần trăm tăng FPS, giảm độ trễ hay giảm nhiệt.

Để so sánh trên iPhone, giữ cùng bố cục, chủ đề, bài nhạc và độ sáng. Thử khi tắt ghi màn hình, sau đó bật ghi và lặp lại. Mở liên tiếp Wi-Fi, AirDrop, Bluetooth, đổi chiều giữa chừng, dừng hơn 3 giây rồi nhấn giữ lần nữa. Kiểm tra cả lần mở đầu tiên và khi dùng liên tục. Nếu ảnh chưa được chuẩn bị hoặc trạng thái vừa đổi, mã có thể cần chụp lại khi bắt đầu chuyển cảnh.

## Chuyển động khi nhấn giữ

- Bật **Kết nối → Tách mô-đun**. Nhấn giữ biểu tượng hoặc phần chữ của ô để mở bảng. Ô được chọn mở ra từ chỗ vừa nhấn. Năm ô còn lại mờ dần tại chỗ. Khi đóng bảng, biểu tượng trở về vị trí ban đầu.
- iOS quyết định khi nào nhận diện nhấn giữ. Khi hệ thống báo mở, hiệu ứng bắt đầu ngay. Mốc di chuyển và độ mờ lấy từ ba lần mở và thu trong IMG_2209.MOV, cùng dữ liệu đã dùng cho bản xem trước ControllCenterPlus-Demo-Toc-Do-iOS.mp4.
- Tính từ lúc hệ thống bắt đầu chuyển cảnh, sau khoảng 0,15 giây biểu tượng đi được gần 90% quãng đường. Khi mở, biểu tượng tới đích sau khoảng 0,23 giây rồi bảng nhún rất nhẹ và ổn định ở khoảng 0,43 giây. Khi thu, biểu tượng đi được khoảng 99% sau 0,26 giây và dừng sau khoảng 0,35 giây. Thời gian vẽ từng khung hình do màn hình và iOS quyết định.
- Bảng mở rộng dùng sáu vị trí theo đúng chức năng. Các nút còn lại hiện dần tại chỗ khi có đủ khoảng trống. Khi đóng, hiệu ứng giữ bố cục đầy đủ đã đo, tránh chụp cả khung bốn nút trung gian. Chữ của ô được chọn đi cùng biểu tượng ở đoạn cuối để tránh chồng lên nhau.
- Nếu chưa đo được đủ sáu nút, hiệu ứng tạm ước tính vị trí theo kích thước cửa sổ. Ảnh chủ đề và tên trạng thái có thể khác đôi chút khi iOS chưa cung cấp đủ dữ liệu. Các vị trí tạm chỉ phục vụ hiển thị.
- Bỏ viền sáng khi bật hoặc tắt kết nối. Hiệu ứng nhún nhẹ, chấm trạng thái và tùy chọn màu vẫn hoạt động. Không có vòng sáng theo ngón tay.
- Khi bật Giảm chuyển động, thiếu thông tin về ô vừa nhấn, đổi hướng màn hình giữa chừng hoặc gặp mặt nạ của tiện ích khác, hiệu ứng riêng có thể nhường chỗ cho chuyển cảnh hệ thống. Mọi thao tác bật, tắt và chọn mạng vẫn do iOS xử lý.

## Cài đặt

Cần CCSupport, PreferenceLoader và MobileSubstrate hoặc gói tương thích. Cài DEB từ trình quản lý gói rồi mở lại Cài đặt và bật ControllCenter Plus. Giữ bản DEB cũ để quay lại nếu cần. Khi thử lần đầu, nên tắt các tweak khác cùng chỉnh bố cục Trung tâm điều khiển để dễ xác định nguyên nhân nếu có lỗi.

## Chức năng

- **Kết nối → Tách mô-đun → Kích thước** có ba lựa chọn cho từng nút. Chọn **Tắt** để ẩn nút trong bố cục thu gọn. Trạng thái kết nối và trình đơn mở rộng do iOS quản lý. Dữ liệu cũ dùng 0 cho 1 × 1, 1 cho 2 × 1. Giá trị mới −1 dành cho Tắt.
- **Âm lượng và độ sáng** bỏ nhóm Biểu tượng. Các khóa màu và vị trí biểu tượng cũ cùng màu chữ tĩnh được bỏ qua và xóa khỏi miền cấu hình hiện tại trong lần ghi thay đổi tiếp theo.
- **Màu chữ** chạy dải bảy màu từ trái qua phải trong 7 giây rồi lặp lại. Chỉ chữ phần trăm và chú thích nhận màu. Giảm chuyển động giữ dải màu tĩnh. Tắt Màu chữ để tự đổi sáng tối.

## Biên dịch trên Linux x86_64

Trên Debian 13 có Bash, curl, tar, xz-utils, sha256sum, Python 3, dpkg-deb, make, trình biên dịch C và các thư viện chạy Clang, chạy từ thư mục gốc của mã nguồn.

```sh
bash Tools/linux-build.sh
```

Script tự tải SDK 16.5 từ Theos, Clang 22.1.8 từ Debian, ld64 609 và llvm-lipo từ bộ công cụ Linux cho iOS, cùng ldid v2.1.5-procursus8. Mỗi tệp được kiểm tra SHA-256 trước khi sử dụng. Thư mục đệm mặc định là `~/.cache/controllcenterplus` hoặc tùy chỉnh bằng CCP_CACHE. Bộ SDK và trình biên dịch chỉ dùng trên máy biên dịch. ZIP không chứa SDK, DEB cũ hay đối tượng đã biên dịch.

Hai tệp DEB nằm trong `packages/`, lần lượt có đuôi `_iphoneos-arm64.deb` và `_iphoneos-arm64e.deb`. Nếu đã có bộ công cụ trong PATH, đặt SDKROOT và LD64 rồi chạy từ thư mục gốc.

```sh
bash Tools/build.sh
bash Tools/build.sh --roothide
bash Tests/run.sh
```

Sau khi sửa Settings.json, chạy `python3 Tools/options.py`. Khi dùng Theos, chọn `THEOS_PACKAGE_SCHEME=rootless` hoặc dùng Theos của RootHide với `THEOS_PACKAGE_SCHEME=roothide`. Đường biên dịch Linux ở trên được dùng để đóng gói bản phát hành này.

## Kiểm tra

Chạy `bash Tests/run.sh --host-only` để kiểm tra phần tính toán và cấu hình trên máy tính. Bộ kiểm tra DEB đối chiếu tài nguyên, các lệnh nạp Mach-O, phiên bản SDK 16.5, iOS 15.0, các đường dẫn của từng môi trường, tên lớp hiệu ứng và chữ ký SHA-256 của cả bốn phần mã. Các kiểm tra này không thay thế chạy trên thiết bị.

## Tách sáu nút

Vào **Cài đặt → ControllCenter Plus → Điều Chỉnh Bố Cục Connectivity → Tách mô-đun**. Công tắc này mặc định tắt để giữ bố cục đang sử dụng.

1. Nhấn giữ một ô trên bản xem trước rồi kéo lên ô khác. Thả tay để lưu. Kéo ra ngoài khung rồi thả để hủy.
2. Chọn **Tắt**, **1 × 1** hoặc **2 × 1** độc lập cho Chế độ máy bay, Dữ liệu di động, Bluetooth, Wi-Fi, AirDrop và Điểm truy cập cá nhân. Kích thước đi theo chức năng khi đổi chỗ.
3. Ô nhỏ hiển thị biểu tượng. Ô lớn có thêm tên và trạng thái. Chấm màu báo nút đang bật. Hình trong Cài đặt dùng trạng thái minh họa. Trung tâm điều khiển đọc trạng thái và dòng mô tả từ iOS.
4. **Đặt lại** chỉ khôi phục thứ tự sáu nút và cỡ 2 × 1. Tắt **Tách mô-đun** để quay về bố cục nhóm đã lưu. Tùy chọn bố cục cũ không bị ghi đè.
5. **Ẩn vòng tròn** và **Màu khi bật** vẫn nằm ở cuối Kết nối. Muốn chỉnh cả sáu góc giống những ô khác, vào **Âm lượng và độ sáng → Tùy chỉnh khác → Bo góc**. Khi chưa bật Bo góc, các ô dùng bán kính của khung hệ thống nếu iOS cung cấp.
6. Khi đã chọn chủ đề và bật thay biểu tượng hoặc hiệu ứng, phần tách giữ lớp biểu tượng gốc để chủ đề có thể vẽ ảnh PNG hoặc hoạt ảnh CA. Khi không dùng chủ đề, sáu biểu tượng nét trắng dùng chung mẫu với phần xem trước.

### Phạm vi và giới hạn

Sáu ô nằm trong một vùng Kết nối của iOS, xếp trên lưới bốn cột, cao từ một đến ba hàng. Nếu ẩn cả sáu nút, vùng chứa vẫn dành một hàng trống. Thao tác đổi vị trí chỉ áp dụng giữa sáu ô. iOS vẫn quản lý một mô-đun Kết nối. Tùy tổng kích thước, một phần hàng cuối có thể trống. Những mô-đun ngoài Kết nối như Máy tính hoặc Quét mã không tự lấp các chỗ đó trong vùng Kết nối.

Khi đổi chỗ giữa các ô khác cỡ, ứng dụng tìm vị trí phù hợp gần điểm thả và dồn các ô còn lại. Tính năng dùng lại nút, trình đơn và trạng thái hệ thống. Khi mở rộng, một lớp hiển thị tạm thời nối ô vừa giữ với nút tương ứng do iOS quản lý. Lớp này không nhận chạm và được gỡ khi chuyển cảnh kết thúc. Nếu không tìm đủ sáu bộ điều khiển phù hợp hoặc khung hiển thị không tương thích, tiện ích ưu tiên bố cục nhóm. Tắt rồi bật lại **Tách mô-đun** để thử nhận diện lại. Việc xác nhận thao tác thật, hiệu ứng của chủ đề riêng và khả năng tương thích với các tweak khác cần thực hiện trên thiết bị.

### Kiểm tra chuyển động trên máy tính

Tệp `Tests/motion.c` dùng trực tiếp các hàm tại `Common/ConnectionMotion.h`. Bộ kiểm tra thử các bước thời gian tương ứng 60, 90 và 120 Hz, hai hướng màn hình, bốn thứ tự ô và các tổ hợp kích thước. Các phép thử xác nhận nhận diện vị trí, giới hạn biểu tượng, điểm đầu, điểm cuối, độ mờ và đảo chiều giữa chừng. Đây là mô phỏng toán học. Tốc độ khung hình và thời gian phản hồi của SpringBoard cần được đo trên máy thật.

## Kiểm tra trên thiết bị

- Nhấn giữ từng ô rồi thu lại. Đặc biệt kiểm tra đúng biểu tượng Bluetooth và Wi-Fi khi chúng đổi cột. Kiểm tra cả vùng chữ lẫn vùng biểu tượng. Quan sát hàng AirDrop và Điểm phát khi kết thúc thu gọn.
- Khi đang mở rộng, đổi trạng thái một nút rồi đóng bảng. Chạm ngay một ô khác. Thử Giảm chuyển động, đóng Trung tâm điều khiển giữa lúc chuyển cảnh và thử lại sau khi mở máy.
- Thử ẩn từng ô và ẩn tất cả, sau đó hiện lại, đặt lại hoặc chuyển sang bố cục nhóm. Kiểm tra trạng thái kết nối không đổi khi ẩn ô.
- Bật và tắt Màu chữ ở cả hai hướng thanh trượt. Kiểm tra phần trăm, chú thích riêng lẻ, mốc 0%, 100%, các mức sáng tối, thao tác kéo liên tục và Giảm chuyển động.

- Sau khi tải lại SpringBoard, mở lần đầu thật chậm và dừng giữa chừng. Đối chiếu mép trái và mép phải của cả vùng với hàng 2 × 1 của iOS. Khoảng cách bên trong vùng đã thu hẹp theo phương án B. Kiểm tra hai bên và đáy của cả sáu vòng tròn ở trạng thái bật và tắt.
- Nhấn giữ, thu lại rồi lập tức nhấn giữ lần nữa. Thử kéo ngược để hủy cử chỉ. Kiểm tra AirDrop và Điểm phát khi thu về và thử tên Wi-Fi dài ở mức Bo góc lớn nhất.
- Mở, đóng Trung tâm điều khiển, thử xoay máy, nhấn giữ một nút rồi thu lại. Kiểm tra nút không bị nhân đôi, mất biểu tượng hay còn lớp nền cũ.
- Chạm cả biểu tượng lẫn vùng chữ. Thử Bluetooth, Wi-Fi, AirDrop và các nút còn lại. Đối chiếu trạng thái với iOS. Kiểm tra nhận cập nhật khi thay đổi kết nối từ Cài đặt.
- Thử cả sáu ô nhỏ, cả sáu ô lớn và các cỡ xen kẽ. Đổi chỗ nhiều lần, thoát Cài đặt và mở lại. Kiểm tra Đặt lại, tắt tách ô, tắt công tắc chính.
- Kiểm tra bốn bố cục nhóm, ẩn vòng tròn, màu khi bật, Bo góc, Tập trung, âm lượng và độ sáng ở cả hai hướng. Thử lại khi đổi giữa chủ đề và Hệ thống.

## Chủ đề

Trong **Trung Tâm Điều Khiển Không Cần Mount**, chọn **Mở thư mục chủ đề**. Mỗi chủ đề nằm trong một thư mục con của **ControllCenter Plus**. Các chủ đề trong thư mục cũ **CCPlus** vẫn được đọc nếu thư mục mới không có chủ đề cùng tên. Với RootHide, dùng thư mục được mở từ Cài đặt. Trên Rootless, ví dụ ảnh cho Chế độ máy bay có thể đặt ở `/var/jb/Library/Application Support/ControllCenter Plus/CuaToi/diy/飞行模式@3x.png`. Tra tên tệp ở `Runtime/IconMap.h`. Hỗ trợ PNG, @2x.png, @3x.png và gói .ca chứa main.caml. Nếu thay tệp đang dùng, chọn Hệ thống rồi chọn lại chủ đề để xóa bộ nhớ đệm. Gói không chứa chủ đề mẫu.

<details>
<summary>Ghi chú các bản trước, từ 1.2.6-12 trở về trước</summary>

## Bản 1.2.6-12

Trong 9 lượt mở ở IMG_2215.MOV, hai cột biểu tượng cùng lệch trái khoảng 97 pixel trước khi giao diện iOS hiện ra. Lúc đó không thấy ba nhãn Máy bay, Wi-Fi và AirDrop. Có thể quan sát rõ ở khoảng 2,2 giây, 10,45 giây và 14,7 giây. Video không hiển thị điểm chạm. Không thể xác định từng lần nhấn bị bỏ qua hay tách riêng chi phí của bộ ghi màn hình từ video.

### Những gì đã sửa

- Kiểm tra đủ sáu vị trí theo hàng và cột. Khi các nút cùng lệch ngang, căn hai mép của lưới theo tâm bảng. Giữ vị trí tương đối của từng nút theo bộ điều khiển thật, kể cả khi Bluetooth và Wi-Fi đổi cột. Bỏ qua phép đo trùng nút, thiếu nút hoặc lệch riêng một hàng.
- Phản hồi nhấn bắt đầu ngay. Bộ theo dõi độ co của nhóm chỉ khởi động nếu ngón tay còn giữ sau 80 mili giây. Bộ theo dõi không tạo ảnh của các ô khác. Lệnh mở của iOS không phụ thuộc vào bộ theo dõi này.
- Khi đang ghi màn hình và có chủ đề, chuẩn bị mỗi lần tối đa một hình nhỏ trong lúc rảnh, nếu còn ít nhất 5 mili giây trước mốc hình tiếp theo. Dừng khi người dùng nhấn ô, khi bảng rời cửa sổ hoặc khi hết thời gian chuẩn bị. Nếu thiếu hình khi iOS yêu cầu mở, mã lấy hình cần thiết ngay lúc chuyển. Không yêu cầu tần số quét tối đa trong lúc ghi. Core Animation vẫn nhận đủ mốc chuyển động.
- Tách hẳn lớp vẽ tạm khỏi nút nhận chạm. Không chuyển ô đang nhận thao tác sang lớp vẽ. Khi kéo từ phần chữ vào biểu tượng trong cùng một ô, giữ nguyên ô đang theo dõi. Khi nút mở rộng của iOS sẵn sàng và người dùng chạm, gỡ lớp vẽ tạm còn sót. Bỏ dữ liệu nhấn cũ khi đã thả quá 100 mili giây.
- Kiểm tra lại trạng thái sau khi hủy mở hoặc đổi chiều. Khi thu, nếu iOS đã trả bố cục ổn định thì phục hồi ngay các ô. Giới hạn số lần chờ bố cục sau khi hiệu ứng thu xong. Không để thông báo của lần trước đóng phiên mới.
- Giữ đường chuyển động theo IMG_2209.MOV. Thời lượng mở là 26/60 giây và thu là 21/60 giây. Vẫn chỉ ô được giữ di chuyển, năm ô khác mờ tại chỗ. Giữ tùy chọn, chủ đề, thanh trượt và hiệu ứng khi đổi trạng thái.

### Kết quả kiểm tra

- `Tests/handoff.c` dùng vị trí đo từ 9 lượt mở, thử sáu điểm bắt đầu và hai chiều. Trong mô hình này, sai số ngang lớn nhất so với tâm nút iOS giảm từ 97,5 xuống 0,5 pixel của video. Cả sáu nhãn có độ mờ bằng 1 ở trạng thái mở. Bộ thử cũng kiểm tra 55.208 tình huống chuẩn bị hình, gồm nhấn giữa chừng và thời gian còn lại quá ít.
- `Tests/stress.c` dùng trực tiếp các hàm C trong bản cài. Mỗi tình huống chọn điểm chạm, đặt độ lệch của nhóm, mô phỏng thời điểm hiển thị, lấy mẫu chuyển động và kiểm tra đường thu, phản hồi chạm cùng điều kiện dừng chuẩn bị ảnh. Đã chạy đủ 1.000.000.000 tình huống, 387.501.943 lần đảo chiều giữa chừng và 916.669.529 trường hợp mô phỏng lỡ một hoặc nhiều nhịp gọi lại. Các nhóm này có thể trùng nhau. Xem kết quả từng phần trong `Tests/stress-results.txt`.
- `Tests/run.sh` chạy nhanh 100.000 tình huống cùng các bài kiểm tra bố cục, cài đặt và chuyển động. Để chạy lại đủ một tỷ tình huống trên máy tính, dùng lệnh sau từ thư mục nguồn.

```sh
bash Tests/stress.sh 1000000000 8
```

Đây là phép thử logic trên máy tính. Bộ thử không chạy UIKit, SpringBoard, trình ghi màn hình hay trình điều khiển cảm ứng trên thiết bị. Chưa có số đo FPS và độ trễ chạm thực tế của bản này trên iPhone.

### Kiểm tra trên iPhone

Cài DEB rootless rồi tải lại SpringBoard. Thử một lượt bình thường và một lượt bật quay màn hình với cùng chủ đề và nhạc đang phát. Chạm nhanh phần chữ và hình trên từng ô. Giữ Wi-Fi rồi Bluetooth, quan sát hai cột và ba nhãn bên trái lúc mở. Thử chạm vào nút ngay khi bảng vừa hiện, thu rồi giữ ngay một ô khác. Khi đổi trạng thái trong bảng, kiểm tra biểu tượng và dòng chữ sau khi đóng. Thử thêm xoay máy, hủy giữa chừng và Giảm chuyển động.

## Bản 1.2.6-11

Trong IMG_2214.MOV, ô Di động nhảy từ vị trí thu gọn tới quá nửa hành trình mở ở khoảng 15,5 giây. Khi mở Bluetooth, các hình ở 20,478 và 20,512 giây gần như trùng nhau, rồi biểu tượng tiến thêm một đoạn lớn ở 20,528 giây. Bản ghi cho thấy nhịp hình không đều. Chỉ từ video chưa thể xác định bao nhiêu khung bị bỏ qua trên màn hình thật và bao nhiêu khung bị mất trong quá trình ghi.

### Thay đổi

- Giữ khung đầu trong lúc iOS chuẩn bị bố cục. Gửi hiệu ứng ngay khi hàm chuyển trạng thái của iOS trả về. Core Animation quyết định mốc bắt đầu chung khi nhận các lớp hình. Thời gian dựng hình trước đó không trừ vào hành trình. Đường chuyển động vẫn lấy từ IMG_2209.MOV với 26/60 giây cho lượt mở và 21/60 giây cho lượt thu.
- Khi nhấn giữ đủ lâu và có chủ đề, chuẩn bị từng ảnh của năm ô phụ nếu còn thời gian trước khung tiếp theo. Ô đang nhấn luôn lấy hình tại thời điểm chuyển. Chỉ dùng lại ảnh khi nút, trạng thái, cấu hình, nội dung và kích thước phù hợp. Sau khi mở, ảnh thu gọn dự phòng được giữ tối đa khoảng hai giây.
- Dùng lại các ô do tweak tạo khi chúng đã rời giao diện thu gọn và không theo dõi chạm. Giữ nút hệ thống trong cây giao diện của iOS. Bỏ các mốc trùng nhau ở đầu và cuối, giữ nguyên thời điểm của các mốc còn lại. Không ép vòng lặp theo dõi trên luồng chính chạy ở tần số cao nhất.
- Xử lý lệnh cùng hướng lặp lại một lần. Khi người dùng đổi hướng giữa chừng, đối chiếu vị trí bảng đang hiển thị với các mốc đã gửi. Nếu không đọc được vị trí đáng tin cậy, dùng thời gian của hiệu ứng. Chỉ sửa lại quỹ đạo tối đa một lần khi nhận bố cục muộn.
- Không tìm thanh trượt trong cây giao diện của nhóm Kết nối đang tách. Gộp các thông báo đổi chữ và bố cục theo từng ô. Khi trạng thái kết nối thay đổi, vẫn cập nhật cả nhóm.

### Kết quả kiểm tra trên máy tính

Bộ thử trong `Tests/playback.c` kiểm tra 4.374 trường hợp với thời gian chuẩn bị 0–160 mili giây và 0–8 lần gọi theo dõi bị lỡ. Thêm 40.608 trường hợp đối chiếu vị trí bảng lúc đổi hướng. Trong mô phỏng sáu lượt mở và sáu lượt thu theo bố cục hai cột có chủ đề, số giá trị gửi cho các thuộc tính chuyển động giảm từ 12.672 xuống 5.389. Các giá trị tại những mốc nhìn thấy vẫn khớp. Phép đếm này không đo FPS, bộ nhớ hay mức sử dụng GPU trên iPhone.

### Thử trên thiết bị

Cài bản rootless và tải lại SpringBoard. Dùng cùng chủ đề, bố cục và bài nhạc cho hai lượt thử, một lượt không quay và một lượt có quay màn hình. Nhấn giữ từng ô, đặc biệt là Di động, Máy bay và Bluetooth. Quan sát lúc bắt đầu mở, lúc thu và khi đóng ngay sau khi vừa mở. Đổi trạng thái một nút trong bảng rồi thu về để kiểm tra biểu tượng và dòng trạng thái. Thử thêm chạm nhanh, thả tay giữa chừng, xoay ngang và bật Giảm chuyển động.

## Bản 1.2.6-10

Trong IMG_2212.MOV, lúc thu Bluetooth khoảng 6,30–6,40 giây, các khung ghi được cách nhau khoảng 50 mili giây. Trong đoạn thu ở IMG_2209.MOV, các khung từ 2,385 đến 2,468 giây cách nhau khoảng 16,7 mili giây. Khoảng cách này cho thấy chỗ khựng trong video, chưa đủ để xác định tốc độ khung hình thực của màn hình.

- Gửi trước chuyển động của bảng, biểu tượng, chữ và phần cắt nền cho Core Animation. Các thành phần dùng chung mốc thời gian. Giữ đường chuyển động từ video iOS gốc và thời lượng mở 26/60 giây, thu 21/60 giây.
- Giới hạn lớp cắt nền trong vùng chứa các ô. Chỉ đặt lại vị trí nút phụ và nhãn khi có dữ liệu mới. Các phép đo chênh tối đa 0,2 điểm so với bố cục đang hiển thị được bỏ qua để tránh tính lại liên tục.
- Hiện dần từng nút phụ và hàng chữ khi đủ chỗ. Khi đổi hướng giữa chừng, giữ tiến độ, độ mờ và độ thu tại lúc đổi hướng. Xử lý trường hợp biểu tượng đi chéo qua hàng chữ khi xoay ngang hoặc đổi thứ tự ô.
- Giữ cách nhấn giữ của iOS, sáu ô, chủ đề và tùy chọn hiện có. Tốc độ khung hình thực tế còn phụ thuộc vào máy, chủ đề và tải của SpringBoard.

### Đối chiếu trên iPhone

Cài gói rootless và tải lại SpringBoard. Dùng cùng bố cục sáu ô lớn như trong IMG_2212.MOV. Thử mở và thu Bluetooth, sau đó Wi-Fi. Quan sát biểu tượng khi đổi cột, lúc các dòng chữ xuất hiện và lúc bảng thu về. Thử chạm đóng ngay khi bảng vừa mở, sau đó thử lại khi xoay ngang. So sánh cả lúc có và không quay màn hình.

Bộ thử trên máy tính kiểm tra 62.784 cặp giá trị độ mờ ở 60, 90 và 120 Hz với nhiều thời điểm bắt đầu lấy mẫu, 408 lần đảo chiều trên các khung mẫu và các bố cục chéo. Các phép thử này kiểm tra dữ liệu cấp cho Core Animation. Chưa chạy bản này trên SpringBoard của iPhone thật.

## Bản 1.2.6-9

- Trong IMG_2211.MOV, ở 1,30 giây AirDrop hiện “Không nhận”, sau đó quay về “Chỉ Danh bạ” vào khoảng 1,36 giây. Bản này giữ dòng trạng thái từ bộ điều khiển trong lúc mở. Nếu nhãn iOS còn giữ nội dung cũ, hiệu ứng chỉ dùng phông và vị trí của nhãn. Khi thiếu trạng thái, hiệu ứng ưu tiên thông tin vừa hiển thị trên ô cùng trạng thái bật hoặc tắt.
- Đo độ thu của cả nhóm trong lúc giữ. Nếu iOS đã trả kích thước về ban đầu khi báo mở, dùng số đo gần nhất trong 85 mili giây. Thời hạn này chỉ dùng để loại số liệu cũ. Chuyển động vẫn bắt đầu ngay khi hệ thống nhận diện nhấn giữ.
- Không thay đổi trạng thái nhận AirDrop hay các kết nối. Giữ nguyên đường chuyển động, thời lượng và cách chuyển nền của bản trước.
- Khi thử trên máy, mở cả sáu ô khi AirDrop ở chế độ Chỉ Danh bạ, sau đó thử lại ở chế độ Không nhận. Kiểm tra cả khi đóng ngay sau khi mở, đổi mạng Wi-Fi, nhấn nhanh để bật tắt và bật Giảm chuyển động.

## Sửa nhấp nháy khi mở và thu bảng Kết nối

Trong IMG_2210.MOV, cả sáu lượt mở đều có một nhịp tối chữ ở đoạn cuối. Khi thu bảng, nền chuyển từ trong mờ sang đen. Ở lượt đầu, hai thời điểm dễ thấy nhất là 1,62 giây và 1,985 giây.

- Bản 1.2.6-8 thay lớp chuyển động bằng giao diện thật trong cùng một lần cập nhật. Hai bộ chữ không còn mờ chồng lên nhau ở cuối lượt mở.
- Nền tạm dùng độ trong ước tính từ video và loại phần giao giữa bảng với năm ô còn lại. Nếu bật Giảm độ trong suốt, nền tạm dùng màu đặc. Chủ đề và màu nền khác có thể làm sắc độ khác hệ thống một chút.
- Lấy hình từng nút trước khi trả bố cục cho iOS. Giữ đĩa nền của nút đang tắt theo tùy chọn Ẩn vòng tròn. Dùng vị trí và phông của nhãn hệ thống khi đo được hai dòng.
- Bản 1.2.6-8 kế thừa độ thu của nhóm khi nhấn giữ và bù các khung hình trễ. Từ 1.2.6-10, Core Animation nhận trước các mốc chuyển động.
- Kiểm tra trên máy tính gồm 120 lịch khung hình ở 60, 90 và 120 Hz, trong đó có trường hợp thiếu 1–3 khung đầu. Các phép thử mô phỏng không xác nhận được kết quả vẽ trực tiếp của SpringBoard.

</details>
