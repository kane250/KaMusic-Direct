import 'kg_config.dart';
import 'kg_signer.dart';

/// 请求身份（会话登录后由 Session 注入）。
class KgIdentity {
  const KgIdentity({
    this.dfid = '-',
    this.mid = '',
    this.uuid = '-',
    this.userid = '0',
    this.token = '',
    this.appid = KgConfig.appidLite,
    this.clientver = KgConfig.clientverLite,
  });

  final String dfid;
  final String mid;
  final String uuid;
  final String userid;
  final String token;
  final int appid;
  final int clientver;
}

/// 构造完成的请求。
class KgRequest {
  const KgRequest({required this.uri, required this.headers, this.body});

  final Uri uri;
  final Map<String, String> headers;
  final String? body;
}

/// URL 与请求头构造（S1 第二批）。纯函数，便于单测。
class KgRequestBuilder {
  KgRequestBuilder._();

  static KgRequest build({
    required String baseUrl,
    required String path,
    required KgIdentity identity,
    Map<String, String> params = const {},
    String router = '',
    String body = '',
    String salt = KgConfig.saltLite,
    int? clientTimeMs,
    Map<String, String> extraHeaders = const {},
  }) {
    // 与参照实现一致：调用方显式传入的参数优先，身份参数只做兜底补齐。
    final query = <String, String>{
      'appid': '${identity.appid}',
      'clientver': '${identity.clientver}',
      'dfid': identity.dfid,
      'mid': identity.mid,
      'uuid': identity.uuid,
      'userid': identity.userid,
      'clienttime': '${clientTimeMs ?? DateTime.now().millisecondsSinceEpoch}',
      ...params,
    };
    if (identity.token.isNotEmpty) query['token'] = identity.token;
    // 签名覆盖除 signature 自身的全部参数；body 参与摘要。
    query['signature'] = KgSigner.signSalt(salt, query, body: body);

    final headers = <String, String>{
      'User-Agent': KgConfig.uaLite,
      'Accept': 'application/json',
      ...KgConfig.riskHeaders,
      ...extraHeaders,
    };
    if (body.isNotEmpty) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
    }
    if (router.isNotEmpty) headers['x-router'] = router;

    return KgRequest(
      uri: Uri.parse('$baseUrl$path').replace(queryParameters: query),
      headers: headers,
      body: body.isEmpty ? null : body,
    );
  }
}
