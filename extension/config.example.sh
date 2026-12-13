# Dashboard settings (sourced by the scripts in bin/). Copy to config.sh and edit.
# Screens in page order, as plugin:instance. plugins/<plugin>.sh defines render();
# the instance name picks that screen's settings below.
SCREENS="weather:hamburg weather:bangalore departures flights:hamburg transit"

# Screen rotation: 2 = landscape, 3 = landscape the other way round, 0 = portrait
ORIENT=2

# Show the next screen automatically every ROTATE seconds (0 = only with the buttons)
ROTATE=300

# Weather + air quality screens (Open-Meteo, plain HTTP, no key). Refreshed once a day.
hamburg_NAME="Hamburg";     hamburg_LAT=53.55;   hamburg_LON=9.99;    hamburg_TZ="Europe/Berlin"
bangalore_NAME="Bengaluru"; bangalore_LAT=12.97; bangalore_LON=77.59; bangalore_TZ="Asia/Kolkata"

# Flight tracker (ADSB.lol, HTTPS, no key). Refreshed every 15 minutes while it is on screen.
FLIGHTS_RADIUS_NM=15
FLIGHTS_EVERY=900

# Departures screen (Transitous API, live). Refreshed every 15 minutes while it is on screen.
# Per stop: _ID (Transitous stop id, find it with /api/v1/geocode?type=STOP&text=...),
# _NAME, _MODES (SUBWAY, METRO = S-Bahn, TRAM, BUS; empty = all), _ROWS
DEPARTURE_STOPS="hbf"
DEPARTURES_EVERY=900
hbf_ID="de-DELFI_de:02000:10950"; hbf_NAME="Hamburg Hbf  U + S"; hbf_MODES="SUBWAY,METRO,SUBURBAN"; hbf_ROWS=4

# Buttons (Kindle 4 NT codes, from the built-in button test)
#   left side: 104 top, 109 bottom. right side: 191. Home 102, Menu 139, Back 158, Keyboard 29
#   5-way: 103 up, 108 down, 105 left, 106 right
FWD_KEYS="109 191 106 108"
BACK_KEYS="104 193 105 103"
REFRESH_KEYS="29 158"
EXIT_KEYS="102"
