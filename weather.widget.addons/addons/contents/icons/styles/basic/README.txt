Atmosphere icon styles
======================
Every folder in here is a style, and shows up by itself in Settings > Appearance > Icon style.

  basic       the weathericons font the widget has always used (its folder holds no pictures)
  cartoon     thick outlines and faces          drawn by tools/make_cartoon_icons.py
  colorful    bright flat pictures
  realistic   shaded clouds, glowing sun        drawn by tools/make_realistic_icons.py

To make one: add a folder (letters, digits, - and _) with square pictures, .svg or .png, called
  clear-day  clear-night  few-day  few-night  partly-day  partly-night  cloudy  overcast  fog  wind
  drizzle  drizzle-day  drizzle-night   rain  rain-day  rain-night  heavyrain
  snow  snow-day  snow-night  heavysnow   sleet  sleet-day  sleet-night   hail
  thunder  thunder-day  thunder-night
and for the hover details
  detail-humidity  detail-dew  detail-home  detail-pressure  detail-sunrise  detail-sunset  detail-daylight
  moon-0 (new)  moon-1 .. moon-7 (waning crescent), as seen from the northern half of the world
They are shown from about 24 pixels up. A missing picture falls back to the basic one.
