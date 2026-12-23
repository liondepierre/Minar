package com.dexterous.flutterlocalnotifications;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.dexterous.flutterlocalnotifications.models.NotificationDetails;
import java.time.Instant;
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
}
