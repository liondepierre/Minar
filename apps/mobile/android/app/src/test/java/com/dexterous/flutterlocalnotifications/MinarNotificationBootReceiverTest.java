package com.dexterous.flutterlocalnotifications;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import android.app.AlarmManager;
import android.content.Intent;
import com.dexterous.flutterlocalnotifications.models.NotificationDetails;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import org.junit.Test;

public class MinarNotificationBootReceiverTest {
  private static final Instant NOW = Instant.parse("2026-12-22T12:00:00Z");

  private NotificationDetails alert(int id, String time, String zone) {
    NotificationDetails alert = new NotificationDetails();
    alert.id = id;
    alert.scheduledDateTime = time;
    alert.timeZoneName = zone;
    return alert;
  }

  @Test
  public void removesPastMainAndPrePrayerAlertsInTheirScheduledTimeZone() {
    assertTrue(MinarNotificationBootReceiver.isExpiredPrayerAlert(
        alert(0, "2026-12-22T12:59:00", "Europe/Copenhagen"), NOW));
    assertTrue(MinarNotificationBootReceiver.isExpiredPrayerAlert(
        alert(200, "2026-12-22T13:00:00", "Europe/Copenhagen"), NOW));
    assertFalse(MinarNotificationBootReceiver.isExpiredPrayerAlert(
        alert(1, "2026-12-22T13:01:00", "Europe/Copenhagen"), NOW));
  }

  @Test
  public void preservesOtherNotificationsAndRepeatingAlerts() {
    assertFalse(MinarNotificationBootReceiver.isExpiredPrayerAlert(
        alert(999, "2026-12-22T11:00:00", "UTC"), NOW));
    NotificationDetails repeating = alert(0, "2026-12-22T11:00:00", "UTC");
    repeating.repeatIntervalMilliseconds = 60000;
    assertFalse(MinarNotificationBootReceiver.isExpiredPrayerAlert(repeating, NOW));
  }

  @Test
  public void supportsLegacyEpochSchedules() {
    NotificationDetails legacy = new NotificationDetails();
    legacy.id = 79;
    legacy.millisecondsSinceEpoch = NOW.minusSeconds(1).toEpochMilli();
    assertTrue(MinarNotificationBootReceiver.isExpiredPrayerAlert(legacy, NOW));
    legacy.millisecondsSinceEpoch = NOW.plusSeconds(1).toEpochMilli();
    assertFalse(MinarNotificationBootReceiver.isExpiredPrayerAlert(legacy, NOW));
  }

  @Test
  public void supportsBootTimeZoneAndExactAlarmActionsOnly() {
    assertTrue(MinarNotificationBootReceiver.isSupportedAction(Intent.ACTION_BOOT_COMPLETED));
    assertTrue(MinarNotificationBootReceiver.isSupportedAction(Intent.ACTION_MY_PACKAGE_REPLACED));
    assertTrue(MinarNotificationBootReceiver.isSupportedAction(Intent.ACTION_TIME_CHANGED));
    assertTrue(MinarNotificationBootReceiver.isSupportedAction(Intent.ACTION_TIMEZONE_CHANGED));
    assertTrue(MinarNotificationBootReceiver.isSupportedAction(
        AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED));
    assertFalse(MinarNotificationBootReceiver.isSupportedAction(null));
    assertFalse(MinarNotificationBootReceiver.isSupportedAction("com.example.UNKNOWN"));
  }

  @Test
  public void onReceiveSafelyIgnoresNullIntent() {
    MinarNotificationBootReceiver receiver = new MinarNotificationBootReceiver();
    receiver.onReceive(null, null);
  }

  @Test
  public void pruneContinuesPastCorruptDateTimeEntry() {
    NotificationDetails corrupt = alert(2, "not-a-date", "Europe/Copenhagen");
    NotificationDetails badZone = alert(3, "2026-12-22T15:00:00", "Invalid/Zone");
    NotificationDetails expired = alert(4, "2026-12-22T11:00:00", "UTC");
    NotificationDetails valid = alert(5, "2026-12-22T15:00:00", "UTC");
    ArrayList<NotificationDetails> list =
        new ArrayList<>(Arrays.asList(corrupt, badZone, expired, valid));

    ArrayList<Integer> removed =
        MinarNotificationBootReceiver.pruneInvalidOrExpiredPrayerAlerts(list, NOW);

    assertEquals(Arrays.asList(2, 3, 4), removed);
    assertEquals(1, list.size());
    assertEquals(Integer.valueOf(5), list.get(0).id);
  }

  @Test
  public void findMatchingPrayerAlertIdsMatchesByEpochAndIncludesPreReminder() {
    long targetEpoch = Instant.parse("2026-12-22T15:30:00Z").toEpochMilli();
    // Main alert id 12 is scheduled at 16:30+01:00 (15:30Z), simulating a drifted pinned alertId.
    NotificationDetails driftedMain = alert(12, "2026-12-22T16:30:00", "Europe/Copenhagen");
    NotificationDetails preReminder = alert(212, "2026-12-22T16:15:00", "Europe/Copenhagen");
    NotificationDetails other = alert(13, "2026-12-22T18:00:00", "Europe/Copenhagen");

    List<Integer> matched = MinarScheduledNotificationAccess.findMatchingPrayerAlertIds(
        Arrays.asList(driftedMain, preReminder, other), targetEpoch);

    assertEquals(Arrays.asList(12, 212), matched);
  }
}
