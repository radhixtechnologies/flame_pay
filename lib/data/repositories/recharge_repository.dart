import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/api_response.dart';
import '../models/operator_model.dart';
import '../models/recharge_plan_model.dart';
import '../models/bill_fetch_model.dart';
import '../models/payment_result_model.dart';

class RechargeRepository {
  final ApiClient _client;

  RechargeRepository({ApiClient? client}) : _client = client ?? ApiClient.instance;

  Future<ApiResponse<Map<String, dynamic>>> checkOperator(String mobile) async {
    return await _client.post<Map<String, dynamic>>(
      ApiEndpoints.rechargeOperatorCheck,
      data: {'mobileNumber': mobile},
      fromJson: (json) => json as Map<String, dynamic>,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> checkDthOperator(String dthNumber) async {
    try {
      final res = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.dthOperatorCheck,
        data: {'dthNumber': dthNumber.trim(), 'dth_number': dthNumber.trim()},
        fromJson: (json) => Map<String, dynamic>.from(json as Map),
      );
      if (res.success && res.data != null) return res;
      return ApiResponse.error(
        res.message.isNotEmpty ? res.message : 'Could not detect DTH operator.',
      );
    } on ApiException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error('DTH operator check failed: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> getDthAdvanceInfo(
    String dthNumber, {
    String? operator,
  }) async {
    try {
      final res = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.dthInfo,
        data: {
          'dthNumber': dthNumber.trim(),
          'dth_number': dthNumber.trim(),
          if (operator != null && operator.trim().isNotEmpty) 'operator': operator.trim(),
        },
        fromJson: (json) => Map<String, dynamic>.from(json as Map),
      );
      if (res.success && res.data != null) return res;
      return ApiResponse.error(
        res.message.isNotEmpty ? res.message : 'Could not fetch DTH customer info.',
      );
    } on ApiException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error('DTH info fetch failed: $e');
    }
  }

  Future<ApiResponse<List<OperatorModel>>> getOperators(String type) async {
    return await _client.get<List<OperatorModel>>(
      ApiEndpoints.rechargeOperators,
      queryParameters: {'type': type},
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => OperatorModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<List<OperatorModel>>> getBillOperators(String category) async {
    return await _client.get<List<OperatorModel>>(
      '/bills/operators',
      queryParameters: {'category': category},
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => OperatorModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<List<RechargePlanModel>>> getPlans(String operatorId, String circle) async {
    return await _client.get<List<RechargePlanModel>>(
      ApiEndpoints.rechargePlans,
      queryParameters: {'operatorId': operatorId, 'circle': circle},
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => RechargePlanModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<BillFetchModel>> fetchBill(
    String billerId,
    String consumerNumber, {
    String? mobile,
  }) async {
    final cleanNum = consumerNumber.trim();
    final cleanMobile = (mobile ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    try {
      final res = await _client.post<BillFetchModel>(
        ApiEndpoints.fetchBill,
        data: {
          'billerId': billerId,
          'consumerNumber': cleanNum,
          if (cleanMobile.length >= 10) 'mobile': cleanMobile.substring(cleanMobile.length - 10),
        },
        fromJson: (json) => BillFetchModel.fromJson(json as Map<String, dynamic>),
      );
      if (res.success && res.data != null) {
        return res;
      }
      return ApiResponse.error(
        res.message.isNotEmpty
            ? res.message
            : 'No unpaid bill found for consumer number $cleanNum under the selected operator.',
      );
    } on ApiException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error(
        'No unpaid bill found for consumer number $cleanNum under the selected operator. Please verify your consumer number and biller.',
      );
    }
  }

  Future<ApiResponse<PaymentResultModel>> processRecharge({
    required String mobileNumber,
    required String operatorId,
    required String circle,
    required double amount,
    required String planId,
    required String paymentMode,
  }) async {
    return await _client.post<PaymentResultModel>(
      ApiEndpoints.rechargePay,
      data: {
        'mobileNumber': mobileNumber,
        'operatorId': operatorId,
        'circle': circle,
        'amount': amount,
        'planId': planId,
        'paymentMode': paymentMode,
      },
      options: Options(receiveTimeout: const Duration(seconds: 65)),
      fromJson: (json) => PaymentResultModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<PaymentResultModel>> processBillPayment({
    required String billerId,
    required String consumerNumber,
    required double amount,
    required String paymentMode,
    String? promoCode,
  }) async {
    return await _client.post<PaymentResultModel>(
      ApiEndpoints.payBill,
      data: {
        'billerId': billerId,
        'consumerNumber': consumerNumber,
        'amount': amount,
        'paymentMode': paymentMode,
        'promoCode': promoCode,
      },
      fromJson: (json) => PaymentResultModel.fromJson(json as Map<String, dynamic>),
    );
  }

  // Cashfree Payment Gateway (UPI Only)
  Future<ApiResponse<Map<String, dynamic>>> createCashfreeOrder({
    required double amount,
    required String mobile,
    required String operator,
    required String circle,
    required String planId,
    required String serviceType,
    String purpose = 'recharge',
  }) async {
    return await _client.post<Map<String, dynamic>>(
      ApiEndpoints.cashfreeCreateOrder,
      data: {
        'amount': amount,
        'mobile': mobile,
        'operator': operator,
        'circle': circle,
        'planId': planId,
        'serviceType': serviceType,
        'purpose': purpose,
      },
      fromJson: (json) => Map<String, dynamic>.from(json as Map),
    );
  }

  Future<ApiResponse<PaymentResultModel>> verifyAndRechargeCashfree({
    required String orderId,
    required double amount,
    required String mobile,
    required String operator,
    required String circle,
    required String planId,
    required String serviceType,
  }) async {
    return await _client.post<PaymentResultModel>(
      ApiEndpoints.cashfreeVerifyAndRecharge,
      data: {
        'orderId': orderId,
        'amount': amount,
        'mobile': mobile,
        'operator': operator,
        'circle': circle,
        'planId': planId,
        'serviceType': serviceType,
      },
      options: Options(receiveTimeout: const Duration(seconds: 65)),
      fromJson: (json) => PaymentResultModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getCashfreeOrderStatus(String orderId) async {
    return await _client.get<Map<String, dynamic>>(
      '${ApiEndpoints.cashfreeOrder}/$orderId',
      fromJson: (json) => Map<String, dynamic>.from(json as Map),
    );
  }
}
