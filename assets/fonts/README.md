# Fonts

Anek for Latin, Telugu and Kannada (`OFL.txt`) and Akaya for the greeting
(`OFL-Akaya.txt`), cut down to what the app needs.

All nine Anek files have the same line metrics: ascent 0.93 and descent 0.27 of
the size. That puts the middle of the letters, measured over every word in
`lib/l10n`, in the middle of their line in all three scripts. Google's own files
have another middle for each script, and then English sits low and Telugu high
in the same button. Set these two numbers again (`hhea` and `OS/2` typo) after
replacing a font.
