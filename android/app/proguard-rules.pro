# Aturan keep wajib untuk plugin Pigeon yang memakai JNI (native interop).
#
# Beberapa plugin Flutter (shared_preferences_android 2.5+, path_provider_android,
# dll) memanggil kode Kotlin lewat JNI. JNI mencari class berdasarkan NAMA saat
# runtime. Di build RELEASE Flutter mengaktifkan R8, dan R8 me-rename class-class
# Kotlin tersebut sehingga setiap panggilan gagal dengan NoSuchMethodError:
# aplikasi macet di splash dan penyimpanan lokal (SharedPreferences) tidak jalan.
# Akibatnya akun yang sudah didaftarkan hilang setelah aplikasi ditutup.
#
# Ini celah resmi yang belum ditutup di package:jni
# (flutter/flutter#194649, dart-lang/native#3732). Enam aturan di bawah menjaga
# class Kotlin yang dicari berdasarkan nama oleh shared_preferences_android
# maupun path_provider_android.
-keep class kotlin.Unit { *; }
-keep class kotlin.Result { *; }
-keep class kotlin.Result$Failure { *; }
-keep class kotlin.coroutines.Continuation { *; }
-keep class kotlin.coroutines.intrinsics.CoroutineSingletons { *; }
-keep class kotlin.coroutines.intrinsics.IntrinsicsKt { *; }
