import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/storage/secure_token_storage.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/datasources/banking_remote_datasource.dart';
import '../../data/datasources/catalog_remote_datasource.dart';
import '../../data/datasources/payment_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/banking_repository_impl.dart';
import '../../data/repositories/catalog_repository_impl.dart';
import '../../data/repositories/payment_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/banking_repository.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../../domain/repositories/payment_repository.dart';
import 'auth_provider.dart';

final secureStorageProvider = Provider<SecureTokenStorage>(
  (ref) => SecureTokenStorage(),
);

final dioClientProvider = Provider<DioClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return DioClient(
    storage: storage,
    onSessionExpired: (reason) {
      ref.read(authProvider.notifier).handleRemoteSessionInvalidated(reason);
    },
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  final storage = ref.watch(secureStorageProvider);
  return AuthRepositoryImpl(
    remote: AuthRemoteDataSource(dio),
    storage: storage,
  );
});

final bankingRepositoryProvider = Provider<BankingRepository>((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return BankingRepositoryImpl(BankingRemoteDataSource(dio));
});

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return CatalogRepositoryImpl(CatalogRemoteDataSource(dio));
});

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return PaymentRepositoryImpl(PaymentRemoteDataSource(dio));
});
