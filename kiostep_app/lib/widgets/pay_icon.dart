import 'package:material_ui/material_ui.dart';

import '../data/models.dart';

/// 결제 방법 그림. 기차·패스트푸드 결제 화면이 함께 쓴다.
IconData payIcon(PayMethod method) => switch (method) {
  PayMethod.card => Icons.credit_card,
  PayMethod.phone => Icons.smartphone,
  PayMethod.coupon => Icons.qr_code_2,
};
