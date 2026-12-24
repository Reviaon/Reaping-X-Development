return {
	Quiet = -48, --@ Decibels of the microphone that count as the quietest talking; below it is room noise and nothing is sent
	Loud = -16, --@ Decibels that count as shouting, a loudness of 1
	Sample = 0.05, --@ Seconds between readings of the microphone
	Open = 0.15, --@ Seconds of talking before the first report, so a knock on the desk or a click isn't a voice
	Hold = 0.45, --@ Seconds of silence that end a sentence; shorter gaps between words don't
	Send = 0.35, --@ Seconds between reports while talking; each is the loudest reading since the last
}
