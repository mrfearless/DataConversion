# ![](./assets/DataConvert_Logo.png) Data Conversion

A data storage unit conversion application written in Win32 assembler

![](./assets/DataConversion1.png)

Built with the following statically compiled libraries:

- [FPU Library x86](https://masm32.com/masmcode/rayfil/fpu.html#fpulib)
- [Masm32 x86](http://masm32.com/download.htm)

From a post on tuts4you.com: https://forum.tuts4you.com/topic/45674-do-you-know-any-file-size-info-calculation-tools/page/2/#findComment-229252

**Features**

- Enter an integer or float value to convert. Accepts characters `0` to `9`, comma `,` and decimal point `.`, ignores all other characters.
- Paste an integer or float value to convert. Accepts characters `0` to `9`, comma `,` and decimal point `.`, ignores all other characters. Also detects keywords to set the initial from and to combo boxes. Keywords (case insensitive): `Bytes`, `Kilobytes`, `KB`, `Megabytes`, `MB`, `Gigabytes`, `GB`, `Terabytes`, `TB`, `Petabytes`, `PB`, `Kibibytes`, `KiB`, `Mebibytes`, `MiB`, `Gibibytes`, `GiB`, `Tebibytes`, `TiB`, `Pebibytes`, `PiB`
- Supports drag and drop of a file to display the file size in bytes.

# Download

The latest release can be downloaded [here](https://github.com/mrfearless/dataconversion/blob/master/conversion.exe?raw=true), or via the [releases](https://github.com/mrfearless/dataconversion/releases) section of this Github repository.

# References

- [File Size Converter](https://filesizeconverter.com/)
- [Data Units Conversion](https://www.gbmb.org/)
- [Scientific Notation Calculator and Converter](https://www.inchcalculator.com/scientific-notation-calculator/)