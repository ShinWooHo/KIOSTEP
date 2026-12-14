import '../models.dart';

/// 서버 없이 화면을 그리기 위한 가짜 데이터.
/// 서버 연동 시 이 파일은 지우고 train_repository.dart의 구현만 바꾸면 됩니다.
class MockTrainData {
  MockTrainData._();

  static const List<Station> stations = [
    Station(id: 'seoul', name: '서울', isMajor: true),
    Station(id: 'yongsan', name: '용산', isMajor: true),
    Station(id: 'gwangmyeong', name: '광명'),
    Station(id: 'suwon', name: '수원', isMajor: true),
    Station(id: 'cheonan_asan', name: '천안아산'),
    Station(id: 'osong', name: '오송'),
    Station(id: 'daejeon', name: '대전', isMajor: true),
    Station(id: 'gimcheon_gumi', name: '김천구미'),
    Station(id: 'dongdaegu', name: '동대구', isMajor: true),
    Station(id: 'gyeongju', name: '경주'),
    Station(id: 'ulsan', name: '울산'),
    Station(id: 'busan', name: '부산', isMajor: true),
    Station(id: 'iksan', name: '익산'),
    Station(id: 'gwangju_songjeong', name: '광주송정', isMajor: true),
    Station(id: 'mokpo', name: '목포'),
    Station(id: 'gangneung', name: '강릉', isMajor: true),
  ];

  static const List<Train> trains = [
    Train(id: 't1', type: 'KTX', number: '101', departTime: '06:00', arriveTime: '08:40', adultPrice: 59800, seatsLeft: 12),
    Train(id: 't2', type: '무궁화호', number: '1201', departTime: '07:10', arriveTime: '12:30', adultPrice: 28600, seatsLeft: 30),
    Train(id: 't3', type: 'KTX', number: '105', departTime: '08:00', arriveTime: '10:38', adultPrice: 59800, seatsLeft: 0),
    Train(id: 't4', type: 'ITX-새마을', number: '1003', departTime: '09:20', arriveTime: '14:05', adultPrice: 42600, seatsLeft: 8),
    Train(id: 't5', type: 'KTX', number: '111', departTime: '11:00', arriveTime: '13:35', adultPrice: 59800, seatsLeft: 3),
    Train(id: 't6', type: 'KTX', number: '121', departTime: '14:30', arriveTime: '17:08', adultPrice: 59800, seatsLeft: 20),
    Train(id: 't7', type: '무궁화호', number: '1209', departTime: '16:00', arriveTime: '21:25', adultPrice: 28600, seatsLeft: 15),
  ];
}
