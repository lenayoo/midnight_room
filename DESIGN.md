# Midnight Room · Player

The existing room pairs a looping film with a single glowing play button. The film carries the identity of each sound. Keep it edge to edge, with enough open space to see the rain or the stars.

## Composition review

    A / centered clock       B / low horizon
    ‹                        ‹
          (29:42)                 open film
        Stormy Night             Stormy Night
        30 60 120                29:42 left
          Pause               ━━━━━━━━●───
                              30   60   120
                               Pause   Stop

Choose B. A large circular clock competes with the moon in the footage. A small warm moon travels along a thin horizon as time elapses. The line is read-only. Keep all controls centered in the lower safe area and back at the upper leading edge. Preserve the existing playing banner.

## Tokens

| Role | Value | Use |
| --- | --- | --- |
| Deep navy | #0B1020 | Lower film scrim and primary button ink |
| Twilight | #1B2440 | Loading sky |
| Soft purple | #3A335C | Lower sky when film is unavailable |
| Moon white | #F4EDE3 | Title, time and secondary actions |
| Warm beige | #D9B99B | Primary action, progress and selected duration |

Use the app's existing OFL families. Set English room names in Cormorant Garamond 600 at 40 logical pixels with 1.1 line height. Use Manrope 500 at 20 with tabular figures for time and 14–16 for actions. Keep the theme's Japanese and Korean families. Allow wrapping and system scaling.

Use 24 side insets, 32 below controls and a 420 maximum content width. Use 8 between related lines and 16–24 between groups. Give every action at least 48 logical pixels of touch height. Keep keyboard focus visible and use a check alongside color for selection. Scroll on short screens. Freeze the film when reduced motion is enabled.

## Listening

Keep room autoplay. Default to 30 minutes. Changing to 60 or 120 minutes starts a fresh interval without restarting the audio or changing pause state. Show remaining minutes and seconds, adding hours when needed. Pause holds the exact remaining interval. Resume continues it. Stop resets to the selected length. Fade the audio over the last ten seconds and reset at zero. Preserve the existing pause on app interruption and require a deliberate resume.
