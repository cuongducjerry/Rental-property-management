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
  final int? electricPrice;
  final int? waterPrice;
  final String? waterBillingType;
  final int? serviceFee;
  final String? serviceFeeType;

  const GeneratedRoomSpec({
    required this.name,
    required this.floor,
    required this.price,
    required this.area,
    required this.maxPeople,
    this.electricPrice,
    this.waterPrice,
    this.waterBillingType,
    this.serviceFee,
    this.serviceFeeType,
  });
}

class RoomGenerator {
  RoomGenerator._();

  /// Chia [totalRooms] đều vào [totalFloors] tầng một cách linh hoạt.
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

  /// Sinh danh sách cấu hình phòng cho nhiều tầng (chia đều từ [startFloor]).
  static List<GeneratedRoomSpec> generate({
    required int totalRooms,
    required int totalFloors,
    String prefix = 'P',
    RoomNamingStyle namingStyle = RoomNamingStyle.floorBased,
    int startFloor = 1,
    int startIndex = 1,
    int defaultPrice = 2500000,
    double defaultArea = 20,
    int defaultMaxPeople = 2,
    int? electricPrice,
    int? waterPrice,
    String? waterBillingType,
    int? serviceFee,
    String? serviceFeeType,
  }) {
    final cleanPrefix = prefix.trim();
    if (cleanPrefix.isEmpty) {
      throw ArgumentError.value(prefix, 'prefix', 'Tiền tố không được để trống');
    }
    if (startFloor <= 0) {
      throw ArgumentError.value(startFloor, 'startFloor', 'Phải lớn hơn 0');
    }
    if (startIndex <= 0) {
      throw ArgumentError.value(startIndex, 'startIndex', 'Phải lớn hơn 0');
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
    var seq = startIndex;

    for (var f = 0; f < distribution.length; f++) {
      final floorNumber = startFloor + f;
      final countOnFloor = distribution[f];
      for (var i = 0; i < countOnFloor; i++) {
        final roomIndexOnFloor = startIndex + i;
        final name = namingStyle == RoomNamingStyle.floorBased
            ? '$cleanPrefix$floorNumber${roomIndexOnFloor.toString().padLeft(2, '0')}'
            : '$cleanPrefix${seq.toString().padLeft(2, '0')}';
        result.add(
          GeneratedRoomSpec(
            name: name,
            floor: floorNumber,
            price: defaultPrice,
            area: defaultArea,
            maxPeople: defaultMaxPeople,
            electricPrice: electricPrice,
            waterPrice: waterPrice,
            waterBillingType: waterBillingType,
            serviceFee: serviceFee,
            serviceFeeType: serviceFeeType,
          ),
        );
        seq++;
      }
    }

    return result;
  }

  /// Sinh danh sách phòng cho 1 tầng cụ thể (dùng khi mở rộng thêm phòng vào tầng có sẵn).
  static List<GeneratedRoomSpec> generateForFloor({
    required int floor,
    required int count,
    String prefix = 'P',
    RoomNamingStyle namingStyle = RoomNamingStyle.floorBased,
    int startIndex = 1,
    int defaultPrice = 2500000,
    double defaultArea = 20,
    int defaultMaxPeople = 2,
    int? electricPrice,
    int? waterPrice,
    String? waterBillingType,
    int? serviceFee,
    String? serviceFeeType,
  }) {
    return generate(
      totalRooms: count,
      totalFloors: 1,
      prefix: prefix,
      namingStyle: namingStyle,
      startFloor: floor,
      startIndex: startIndex,
      defaultPrice: defaultPrice,
      defaultArea: defaultArea,
      defaultMaxPeople: defaultMaxPeople,
      electricPrice: electricPrice,
      waterPrice: waterPrice,
      waterBillingType: waterBillingType,
      serviceFee: serviceFee,
      serviceFeeType: serviceFeeType,
    );
  }
}
