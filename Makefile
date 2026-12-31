KICKASS ?= kickass/KickAss.jar

culture.prg: culture.asm
	java -jar $(KICKASS) culture.asm -o culture.prg -symbolfile
	@size=$$(stat -c %s culture.prg); echo "culture.prg: $$size of 1024 bytes"; test $$size -le 1024

run: culture.prg
	x64sc -autostartprgmode 1 culture.prg

clean:
	rm -f culture.prg culture.sym

.PHONY: run clean
.DELETE_ON_ERROR:
