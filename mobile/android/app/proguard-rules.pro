# Glance makes action callbacks by reflection and tells widgets apart by class name.
-keep class * extends androidx.glance.appwidget.action.ActionCallback { <init>(); }
-keep class * extends androidx.glance.appwidget.GlanceAppWidget
