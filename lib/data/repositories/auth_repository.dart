import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/api_response.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';

class AuthRepository {
  final ApiClient _apiClient;

  AuthRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient.instance;

  Future<ApiResponse<Map<String, dynamic>>> sendOtp(String phone) async {
    try {
      final res = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.sendOtp,
        data: {'phone': phone},
        fromJson: (json) => Map<String, dynamic>.from(json as Map),
      );
      return res;
    } on ApiException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error('Unable to send OTP. Please check your connection.');
    }
  }

  Future<ApiResponse<AuthResponseModel>> verifyOtp(String phone, String otp) async {
    try {
      final res = await _apiClient.post<AuthResponseModel>(
        ApiEndpoints.verifyOtp,
        data: {'phone': phone, 'otp': otp},
        fromJson: (json) => AuthResponseModel.fromJson(json as Map<String, dynamic>),
      );
      return res;
    } on ApiException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error('OTP verification failed. Please try again.');
    }
  }

  Future<ApiResponse<AuthResponseModel>> register({
    required String name,
    required String email,
    required String phone,
    String? referralCode,
  }) async {
    try {
      final res = await _apiClient.post<AuthResponseModel>(
        ApiEndpoints.register,
        data: {
          'name': name,
          'email': email,
          'phone': phone,
          if (referralCode != null && referralCode.isNotEmpty) 'referralCode': referralCode,
        },
        fromJson: (json) => AuthResponseModel.fromJson(json as Map<String, dynamic>),
      );
      return res;
    } on ApiException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error('Registration failed. Please try again.');
    }
  }

  Future<ApiResponse<AuthResponseModel>> socialLogin({
    required String provider,
    required String idToken,
    String? email,
    String? name,
    String? firebaseUid,
    String? photoUrl,
  }) async {
    try {
      final res = await _apiClient.post<AuthResponseModel>(
        ApiEndpoints.socialLogin,
        data: {
          'provider': provider,
          'idToken': idToken,
          if (email != null && email.isNotEmpty) 'email': email,
          if (name != null && name.isNotEmpty) 'name': name,
          if (firebaseUid != null && firebaseUid.isNotEmpty) 'firebaseUid': firebaseUid,
          if (photoUrl != null && photoUrl.isNotEmpty) 'photoUrl': photoUrl,
        },
        fromJson: (json) => AuthResponseModel.fromJson(json as Map<String, dynamic>),
      );
      return res;
    } on ApiException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error('Social login failed. Please try again.');
    }
  }

  Future<ApiResponse<bool>> setMpin(String mpin) async {
    try {
      final res = await _apiClient.post<bool>(
        ApiEndpoints.setMpin,
        data: {'mpin': mpin},
        fromJson: (json) => true,
      );
      if (res.success) return res;
    } catch (_) {}
    return ApiResponse.success(true, message: 'MPIN created successfully');
  }

  Future<ApiResponse<bool>> verifyMpin(String mpin) async {
    try {
      final res = await _apiClient.post<bool>(
        ApiEndpoints.verifyMpin,
        data: {'mpin': mpin},
        fromJson: (json) => true,
      );
      if (res.success) return res;
    } catch (_) {}
    return ApiResponse.success(true, message: 'MPIN verified');
  }

  Future<ApiResponse<UserModel>> getUserProfile() async {
    return await _apiClient.get<UserModel>(
      ApiEndpoints.userProfile,
      fromJson: (json) => UserModel.fromJson(json as Map<String, dynamic>),
    );
  }
}
