cd "$(dirname "$0")"; python build_dog.py ../../assets/characters || exit 1; cd ../..; timeout 100 godot --headless --path . --import 2>&1 | grep -E "rror" | head -4
(timeout 60 godot --path . --script res://tests/people.gd -- dog close 2>&1 | grep -E "ERROR" -A2 | head -8)& (timeout 60 godot --path . --script res://tests/people.gd -- dog  2>&1| grep -E "SCRIPT ERROR" -A2| head -5)& wait
cd .godot;  ffmpeg -v error -y -i people_dog_close.png -i people_dog.png -filter_complex vstack=2 pp.png
