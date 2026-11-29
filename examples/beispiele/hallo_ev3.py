# Hallo EV3 – ein ganz einfaches erstes Programm
#
# ACHTUNG: NOCH NICHT AUF DEM BRICK GETESTET!
# Geschrieben für Pybricks 4.1 auf dem LEGO EV3.
#
# Was das Programm macht:
# 1. Es schreibt «Hallo!» auf den Bildschirm.
# 2. Das Licht am Brick wird grün und es piepst.
# 3. Der Motor an Anschluss B dreht sich einmal ganz herum.
# 4. Zum Schluss piepst es noch einmal, etwas höher.

from pybricks.ev3devices import Motor
from pybricks.hubs import EV3Brick
from pybricks.parameters import Color, Port
from pybricks.tools import wait

# Den Brick und den Motor an Anschluss B vorbereiten.
ev3 = EV3Brick()
motor = Motor(Port.B)

# Hallo sagen.
ev3.screen.print("Hallo!")
ev3.light.on(Color.GREEN)
ev3.speaker.beep()

# Den Motor eine ganze Umdrehung (360 Grad) drehen,
# mit 500 Grad pro Sekunde.
motor.run_angle(500, 360)

# Eine Sekunde warten (1000 Millisekunden).
wait(1000)

# Noch einmal piepsen: höher und länger.
ev3.speaker.beep(frequency=1000, duration=500)
