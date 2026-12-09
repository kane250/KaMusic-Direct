/// 酷狗协议常量（S1）。取值来自 KugouMusic.NET 的 KuGouConfig / SignatureHandler。
library;

class KgConfig {
  KgConfig._();

  // 身份
  static const appidLite = 3116;
  static const clientverLite = 11440;
  static const uaLite = 'Android15-1070-11083-46-0-DiscoveryDRADProtocol-wifi';
  static const appidWeb = 1001;
  static const clientverWeb = 11040;
  static const srcappidWeb = 2919;
  static const appidOfficial = 1005;
  static const clientverOfficial = 20489;

  // 签名盐
  static const saltLite = 'LnT6xpN3khm36zse0QzvmgTZ3waWdRSA';
  static const saltOfficial = 'OIlwieks28dk2k092lksi2UIkp';
  static const saltV5 = '185672dd44712f60bb1736df5a377e82';
  static const saltWeb = 'NVPh5oo715z5DIWAeQlhMDsWXXQV4hwt';
  static const saltCloud = 'ebd1ac3134c880bda6a2194537843caa0162e2e7';

  // 域名
  static const hostGateway = 'https://gateway.kugou.com';
  static const hostSearch = 'https://complexsearch.kugou.com';
  static const hostTracker = 'https://trackercdn.kugou.com';
  static const hostFm = 'https://fm.service.kugou.com';
  static const hostUserService = 'https://userservice.kugou.com'; // 设备注册
  static const hostLogin = 'https://loginserviceretry.kugou.com'; // v7 登录
  static const hostLoginWeb = 'https://login-user.kugou.com'; // 扫码
  static const hostLyrics = 'https://lyrics.kugou.com';
  static const hostCloud = 'https://mcloudservice.kugou.com';
  static const hostListen = 'https://listenservice.kugou.com';
  static const hostVip = 'https://kugouvip.kugou.com';

  /// 四个固定风控头（SignatureHandler 中硬编码）。
  static const riskHeaders = <String, String>{
    'kg-rc': '1',
    'kg-thash': '5d816a0',
    'kg-rec': '1',
    'kg-rf': 'B9EDA08A64250DEFFBCADDEE00F8F25F',
  };

  static const requestTimeout = Duration(seconds: 12);
}
