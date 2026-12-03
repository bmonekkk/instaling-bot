package com.bmoneczek.instalingbot;

import android.Manifest;
import android.app.Notification;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;

import java.util.Calendar;

public class ReminderReceiver extends BroadcastReceiver {

    private static final int NOTIFICATION_ID = 9;

    @Override
    public void onReceive(Context context, Intent intent) {
        SharedPreferences prefs = context.getSharedPreferences("instaling-bot", Context.MODE_PRIVATE);
        if (!prefs.getBoolean("reminder", false)) return;
        if (Build.VERSION.SDK_INT >= 33
                && context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            return;
        }

        Calendar now = Calendar.getInstance();
        String today = MainActivity.dateKey(now);

        // The repeat alarm keeps firing, but a session completed today silences
        // every later reminder until the next day.
        if (today.equals(prefs.getString("last_session_date", ""))) return;

        // A met weekly goal silences reminders until the next Monday.
        int weeklyGoal = prefs.getInt("reminder_weekly_goal", 0);
        if (weeklyGoal > 0
                && MainActivity.weekKey(now).equals(prefs.getString("week_key", ""))
                && prefs.getInt("week_sessions", 0) >= weeklyGoal) {
            return;
        }

        // Never notify before the configured time, even if an inexact alarm is
        // delivered early.
        int hour = prefs.getInt("reminder_hour", 17);
        int minute = prefs.getInt("reminder_minute", 0);
        if (now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE) < hour * 60 + minute) return;

        // With repeats disabled only one notification per day is allowed.
        boolean repeat = prefs.getInt("reminder_repeat", 0) > 0;
        if (!repeat && today.equals(prefs.getString("last_notified_date", ""))) return;

        boolean english = "en".equals(prefs.getString("language", "pl"));
        String title = english ? "Time for today's InstaLing session" : "Czas na dzisiejszą sesję na InstaLing";
        String text = english
                ? "Open instaling-bot and start a session. You can turn this reminder off in the app."
                : "Otwórz instaling-bot i rozpocznij sesję. Przypomnienie wyłączysz w aplikacji.";

        Intent open = new Intent(context, MainActivity.class);
        open.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent content = PendingIntent.getActivity(context, 8, open,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Notification.Builder builder = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                ? new Notification.Builder(context, "reminders")
                : new Notification.Builder(context);
        builder.setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(new Notification.BigTextStyle().bigText(text))
                .setContentIntent(content)
                .setAutoCancel(true);

        NotificationManager manager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (manager != null) manager.notify(NOTIFICATION_ID, builder.build());
        prefs.edit().putString("last_notified_date", today).apply();
    }
}