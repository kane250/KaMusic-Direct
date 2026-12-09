/// 酷狗协议常量（直连改造 S1）。只收录有明确出处的值，未知项标 TODO。
library;

class KgConfig {
  KgConfig._();

  static const appidLite = 3116;
  static const clientverLite = 11440;
  static const uaLite = 'Android15-1070-11083-46-0-DiscoveryDRADProtocol-wifi';

  static const appidWeb = 1001;
  static const clientverWeb = 11040;
  static const srcappidWeb = 2919;

  static const appidOfficial = 1005;
  static const clientverOfficial = 20489;

  static const saltLite = 'LnT6xpN3khm36zse0QzvmgTZ3waWdRSA';
  static const saltOfficial = 'OIlwieks28dk2k092lksi2UIkp';
  static const saltV5 = '185672dd44712f60bb1736df5a377e82';
  static const saltWeb = 'NVPh5oo715z5DIWAeQlhMDsWXXQV4hwt';

  static const hostGateway = 'https://gateway.kugou.com';
  static const hostSearch = 'https://complexsearch.kugou.com';
  static const hostTracker = 'https://trackercdn.kugou.com';
  static const hostFm = 'https://fm.service.kugou.com';

  // TODO(S1): 登录/设备注册/云盘域名与 kg-rc 等风控头、KRC 密钥待对照参照实现补齐。
  static const hostLogin = '';
  static const hostDeviceRegister = '';
  static const hostCloud = '';
  static const riskHeaders = <String, String>{};
  static const krcKey = <int>[];

  static const requestTimeout = Duration(seconds: 12);
}
