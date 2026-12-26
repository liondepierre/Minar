package com.dexterous.flutterlocalnotifications;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;

import com.dexterous.flutterlocalnotifications.models.NotificationDetails;
import com.dexterous.flutterlocalnotifications.models.NotificationStyle;
import com.dexterous.flutterlocalnotifications.models.ScheduleMode;
import com.dexterous.flutterlocalnotifications.models.styles.DefaultStyleInformation;
import com.google.gson.Gson;
import com.google.gson.reflect.TypeToken;
import java.lang.reflect.Type;
import java.util.ArrayList;
import java.util.Collections;
import org.junit.Test;

public class NotificationDetailsSchemaTest {
  @Test
  public void prayerAlertDetailsRoundTripThroughPluginGson() {
    Gson gson = MinarScheduledNotificationAccess.buildGson();
    NotificationDetails original = MinarScheduledNotificationAccess.buildPrayerAlertDetails(
        14,
        "Maghrib (17:34)",
        "Time for Maghrib prayer.",
        "2026-12-26T17:34:00",
        "Europe/Copenhagen",
        true,
        "minar-prayer-v1:1798302840000:true");

    String json = gson.toJson(original);
    assertTrue(json.contains("\"DefaultStyleInformation\""));
    assertTrue(json.contains("\"exactAllowWhileIdle\""));
    assertTrue(json.contains("\"minar_prayer_channel\""));

    NotificationDetails decoded = gson.fromJson(json, NotificationDetails.class);
    assertNotNull(decoded);
    assertEquals(Integer.valueOf(14), decoded.id);
    assertEquals("Maghrib (17:34)", decoded.title);
    assertEquals("Time for Maghrib prayer.", decoded.body);
    assertEquals("minar_prayer_channel", decoded.channelId);
    assertEquals("Minar Prayer Notifications", decoded.channelName);
    assertEquals("Notifications for daily salah prayer times", decoded.channelDescription);
    assertEquals(Boolean.TRUE, decoded.channelShowBadge);
    assertEquals(Integer.valueOf(5), decoded.importance);
    assertEquals(Integer.valueOf(2), decoded.priority);
    assertEquals(Boolean.TRUE, decoded.playSound);
    assertEquals(Boolean.TRUE, decoded.enableVibration);
    assertEquals(Boolean.TRUE, decoded.autoCancel);
    assertEquals(NotificationStyle.Default, decoded.style);
    assertTrue(decoded.styleInformation instanceof DefaultStyleInformation);
    assertEquals(ScheduleMode.exactAllowWhileIdle, decoded.scheduleMode);
    assertEquals("2026-12-26T17:34:00", decoded.scheduledDateTime);
    assertEquals("Europe/Copenhagen", decoded.timeZoneName);
    assertEquals("minar-prayer-v1:1798302840000:true", decoded.payload);

    // Verify list cache format matches ScheduledNotificationBootReceiver deserialization.
    String listJson = gson.toJson(new ArrayList<>(Collections.singletonList(original)));
    Type listType = new TypeToken<ArrayList<NotificationDetails>>() {}.getType();
    ArrayList<NotificationDetails> listDecoded = gson.fromJson(listJson, listType);
    assertNotNull(listDecoded);
    assertEquals(1, listDecoded.size());
    assertEquals(Integer.valueOf(14), listDecoded.get(0).id);
    assertEquals(ScheduleMode.exactAllowWhileIdle, listDecoded.get(0).scheduleMode);
  }
}
