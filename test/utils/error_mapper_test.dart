import 'package:flutter_application_6_aas/utils/error_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('AppException ditampilkan apa adanya', () {
    expect(
      mapErrorToMessage(const AppException('Pesan khusus')),
      'Pesan khusus',
    );
  });

  test('PostgrestException dipetakan berdasarkan kode', () {
    expect(
      mapErrorToMessage(const PostgrestException(message: 'x', code: '23505')),
      'Data yang sama sudah ada.',
    );
    expect(
      mapErrorToMessage(const PostgrestException(message: 'x', code: '42501')),
      'Kamu tidak memiliki akses untuk tindakan ini.',
    );
    expect(
      mapErrorToMessage(const PostgrestException(message: 'boom')),
      'Terjadi kesalahan pada server. Coba lagi beberapa saat.',
    );
  });

  test('AuthException kredensial salah', () {
    expect(
      mapErrorToMessage(
        const AuthException('Invalid login credentials', statusCode: '400'),
      ),
      'Email atau password salah.',
    );
  });

  test('StorageException berdasarkan status code', () {
    expect(
      mapErrorToMessage(const StorageException('forbidden', statusCode: '403')),
      contains('tidak memiliki akses'),
    );
    expect(
      mapErrorToMessage(const StorageException('too large', statusCode: '413')),
      contains('5 MB'),
    );
  });

  test('error jaringan dikenali tanpa import dart:io', () {
    expect(
      mapErrorToMessage(Exception('SocketException: Failed host lookup')),
      contains('Tidak dapat terhubung'),
    );
    expect(
      mapErrorToMessage(Exception('TimeoutException after 0:00:10')),
      contains('terlalu lama'),
    );
  });

  test('error tak dikenal memakai pesan umum', () {
    expect(
      mapErrorToMessage(StateError('aneh')),
      'Terjadi kesalahan yang tidak terduga. Coba lagi.',
    );
  });
}
