# R8 rules for release builds.

# WorkManager (pulled in by Google Mobile Ads) creates its Room database by
# reflection: Room looks up the generated "<Database>_Impl" class by name and
# calls its no-arg constructor. Without these rules R8 renames/strips it and
# the app crashes at launch with:
#   "Failed to create an instance of androidx.work.impl.WorkDatabase"
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
