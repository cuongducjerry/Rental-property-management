/// Sinh danh sách phòng mặc định theo số phòng, số tầng và tiền tố tên phòng.
library;

enum RoomNamingStyle {
  /// P101, P102 (tầng 1); P201, P202 (tầng 2).
  floorBased,

  /// P01, P02, P03, P04 (nối tiếp qua các tầng).
  sequential,
}

class GeneratedRoomSpec {
  final String name;
  final int floor;
  final int price;
  final double area;
  final int maxPeople;

  const GeneratedRoomSpec({
    required this.name,
    required this.floor,
    required this.price,
    required this.area,
    required this.maxPeople,
  });
}

class RoomGenerator {
  RoomGenerator._();

  /// Chia [totalRooms] đều vào [totalFloors] tầng một cách linh hoạt.
  /// Ví dụ: 4 phòng, 2 tầng -> Tầng 1: 2 phòng, Tầng 2: 2 phòng.
  /// 5 phòng, 2 tầng -> Tầng 1: 3 phòng, Tầng 2: 2 phòng.
  static List<int> distributeRoomsPerFloor({
    required int totalRooms,
    required int totalFloors,
  }) {
    if (totalRooms <= 0) {
      throw ArgumentError.value(totalRooms, 'totalRooms', 'Phải lớn hơn 0');
    }
    if (totalFloors <= 0) {
      throw ArgumentError.value(totalFloors, 'totalFloors', 'Phải lớn hơn 0');
    }
    if (totalFloors > totalRooms) {
      throw ArgumentError('Số tầng ($totalFloors) không thể lớn hơn số phòng ($totalRooms)');
    }

    final base = totalRooms ~/ totalFloors;
    final remainder = totalRooms % totalFloors;

    return List<int>.generate(
      totalFloors,
      (i) => base + (i < remainder ? 1 : 0),
    );
  }

  /// Sinh danh sách cấu hình phòng mặc định.
  static List<GeneratedRoomSpec> generate({
    required int totalRooms,
    required int totalFloors,
    String prefix = 'P',
    RoomNamingStyle namingStyle = RoomNamingStyle.floorBased,
    int defaultPrice = 2500000,
    double defaultArea = 20,
    int defaultMaxPeople = 2,
  }) {
    final cleanPrefix = prefix.trim();
    if (cleanPrefix.isEmpty) {
      throw ArgumentError.value(prefix, 'prefix', 'Tiền tố không được để trống');
    }
    if (defaultPrice < 0) {
      throw ArgumentError.value(defaultPrice, 'defaultPrice', 'Giá phòng không được âm');
    }
    if (defaultArea <= 0) {
      throw ArgumentError.value(defaultArea, 'defaultArea', 'Diện tích phải lớn hơn 0');
    }
    if (defaultMaxPeople <= 0) {
      throw ArgumentError.value(defaultMaxPeople, 'defaultMaxPeople', 'Số người phải lớn hơn 0');
    }

    final distribution = distributeRoomsPerFloor(
      totalRooms: totalRooms,
      totalFloors: totalFloors,
    );

    final result = <GeneratedRoomSpec>[];
    var seq = 1;

    for (var f = 0; f < distribution.length; f++) {
      final floorNumber = f + 1;
      final countOnFloor = distribution[f];
      for (var index = 1; index <= countOnFloor; index++) {
        final name = namingStyle == RoomNamingStyle.floorBased
            ? '$cleanPrefix$floorNumber${index.toString().padLeft(2, '0')}'
            : '$cleanPrefix${seq.toString().padLeft(2, '0')}';
        result.add(
          GeneratedRoomSpec(
            name: name,
            floor: floorNumber,
            price: defaultPrice,
            area: defaultArea,
            maxPeople: defaultMaxPeople,
          ),
        );
        seq++;
      }
    }

    return result;
  }
}
