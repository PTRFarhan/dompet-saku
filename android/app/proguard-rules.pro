# Database WorkManager (Room) dibuat lewat refleksi, jangan dihapus R8.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.** { *; }

# Kode Android Dompet Saku (pembaca notifikasi, worker, channel).
-keep class com.dompetsaku.app.** { *; }
