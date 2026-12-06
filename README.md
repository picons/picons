# PICONS

All the full resolution channel logos and their link to the actual channel (=serviceref) are kept up2date in this repository. The end result are picons for Enigma2 tuners and Kodi mediacenter in combination with a compatible PVR backend.

## BUILDING THE PICONS

Supported platforms: [Ubuntu](https://ubuntu.com/download) / [Debian](https://www.debian.org/distrib/) (recent versions) and [WSL2](https://learn.microsoft.com/en-us/windows/wsl/install) running either of the two.

> **WSL2 note:** Clone the repository into your **Linux home directory** (e.g. `~/picons`), not into a Windows-mounted path like `/mnt/c/`. Storing the files on the Linux filesystem gives significantly better I/O performance and avoids permission and symlink issues that arise when working across the WSL2/Windows boundary. You can still access the output files from Windows via the UNC path `\\wsl$\<distro>\home\<your-username>\picons\build-output` in File Explorer.

Download the repository by using one of the following commands:

```shell
# Install dependencies (Ubuntu / Debian / WSL2)
sudo apt-get install git binutils pngquant imagemagick librsvg2-bin jq

# Clone the repository
git clone https://github.com/picons/picons.git ~/picons
```

Next, copy the required files to the folder [build-input](build-input).

We will start the creation of the servicelist and the picons with the following commands:

```shell
cd ~/picons
./1-build-servicelist.sh
./2-build-picons.sh
```

Take a look at the folder [build-output](build-output) for the results.

TIP: To automate the building process, you can also use some of the following commands:

```shell
./1-build-servicelist.sh utf8snp
./1-build-servicelist.sh snp
./1-build-servicelist.sh srp
./2-build-picons.sh utf8snp
./2-build-picons.sh snp
./2-build-picons.sh srp
./2-build-picons.sh utf8snp-full
./2-build-picons.sh snp-full
./2-build-picons.sh srp-full
```
**Building SRP for specific providers and orbital positions**
You can build Service Reference Picons for specific satellite orbital positions, Cable and Terrestrial providers

```shell
./1-build-servicelist.sh srp
```
A list of positions will be presented. Select the ones you want. You can select the numbered position, orbital position, name or ONID and namespace combination.
For multiple selections, use a comma. Example below.
```
105,106,107,28.2E,uk freeview
or 
28.2E,23.5E,19.2E,13E,uk freeview,nld ziggo,531_EEEE0000

```

If you didn't pass `--name=`, you'll then be asked to name the build:

```
Enter a name for this build, e.g. astra-1-and-2 (optional, press enter to skip): astra-1-and-2
```

Press enter to skip it, or type a name to use instead of `--name=`. Either way the result is the same - it's just a way to be asked for a name interactively instead of typing it on the command line up front.

You can also build the list with options selected by the following.

```shell
./1-build-servicelist.sh srp --filter="13E,19.2E,23.5E,28.2E,uk freeview,nld ziggo,531_EEEE0000"
```

The above creates the `servicelist-enigma2-srp.txt` file. Start the build with the following.

```shell
./2-build-picons.sh srp
```

If you want to build more than one filtered package without one overwriting the other - say, one for Astra 19.2E/28.2E and a separate one for another set of providers - give each build a `--name=` on both scripts:

```shell
./1-build-servicelist.sh srp --name=astra-1-and-2 --filter=19.2E,28.2E
./2-build-picons.sh srp --name=astra-1-and-2

./1-build-servicelist.sh srp --name=other-providers --filter=233A_EEEE0000
./2-build-picons.sh srp --name=other-providers
```

This writes `servicelist-enigma2-srp-astra-1-and-2.txt` and `servicelist-enigma2-srp-other-providers.txt` side by side instead of overwriting the plain `servicelist-enigma2-srp.txt`, and the name also appears in the resulting package version so the two builds' output files can be told apart. Use dashes rather than spaces in the name. Both flags are optional and can be left off entirely - doing so builds and packages exactly as described above, using the plain `servicelist-enigma2-srp.txt` file.

The same two builds, done interactively instead of with `--filter=`/`--name=`:

```shell
./1-build-servicelist.sh srp
# Enter number(s)...: 19.2E,28.2E
# Enter a name for this build...: astra-1-and-2
./2-build-picons.sh srp --name=astra-1-and-2

./1-build-servicelist.sh srp
# Enter number(s)...: 233A_EEEE0000
# Enter a name for this build...: other-providers
./2-build-picons.sh srp --name=other-providers
```

`2-build-picons.sh` always needs `--name=` to pick which build to package, whichever way you built the servicelist.

**Building UTF8SNP from a named index file**
You can build a package from a smaller index file kept in `build-source`. Name it `<name>_utf8snp.index` (always an underscore before `utf8snp.index`, hyphens inside the name if needed), for example `uk-roi_utf8snp.index`. No servicelist step is needed:

```shell
./2-build-picons.sh utf8snp-full --indexname=uk-roi
```

Only the logos listed in that file are built. The package is named `utf8snp-uk-roi...` and is written to its own folder, `build-output/binaries-utf8snp-uk-roi`. (Building the whole index with `./2-build-picons.sh utf8snp-full` keeps `full` in the name.)

To merge several index files into one package, separate the names with a comma, e.g. `--indexname=uk-roi,germany`. If a channel name is in more than one file, the first one listed wins.

To choose the package name yourself, add `--packagename=`, e.g. `--indexname=uk-roi,germany --packagename=uk-de` gives `utf8snp-uk-de...`. Add `--ipk-only` to build just the ipk files and skip the tar files.


## SNP - SERVICE NAME PICONS

We are no longer updating the SNP index files. The following is for reference purposes:

The idea behind SNP is that a simplified name derived from the channel name is used to lookup a channel logo. The idea and code was first implemented by OpenVIX for Enigma2 receivers. Any developer currently using the serviceref method as a way to lookup a logo and would like to implement this alternative, can find the code used to generate the simplified name at the OpenVIX github [repository](https://github.com/OpenViX/enigma2/blob/master/lib/python/Components/Renderer/Picon.py).

Service Name Picon code in Enigma2 only allows a-z and 0-9 and no other characters such as `+` , `&`, `*`, `(`  and others. This is okay for channels that use the western alphabet without accents or special characters but not for Arabic ( اسم قناتي ) Bulgarian ( Диема ХД ) or even western European ( Áèíöúñ ).


## UTF8 SNP - UTF8 SERVICE NAME PICONS
Following [an OpenPLi commit](https://github.com/OpenPLi/enigma2/commit/2e7479e22eb2694fa1071f2429aad5721c663e1f) in April 2024, the picon code in Enigma2 images was updated to support unicode names, overcoming the limitations of SNP. In essence the picon names match the channel names in lower case. System characters and a few characters are not allowed. A full stop at the end of a channel name is also not allowed.

The following characters are not allowed:

```
<   (less than)
>   (greater than)
:   (colon)
"   (double quote)
/   (forward slash)
\   (backslash)
|   (vertical bar or pipe)
?   (question mark)
*   (asterisk)
```


More details about UTF8 here: 
https://en.wikipedia.org/wiki/UTF-8


## FOLDER OVERVIEW

### ~/picons/build-input

#### Enigma2 servicelist creation

Copy your `enigma2` folder, probably located in `/etc` on your box into this folder.

#### TvHeadend servicelist creation

> **Prerequisites:** Before using the generator with TvHeadend, you must enable picons in the server by defining a destination folder under **Configuration -> General -> Base**. Without this step the generator will not work.

Use the servers API and directly ask the server about all channels by creating a file called `tvheadend.serverconf`. The file can contain the following values:

```shell
# hostname or ip address of tvheadend server (default: "localhost")
TVH_HOST="localhost"
# port of tvheadend API (default: 9981)
TVH_PORT="9981"
# tvheadend user name
TVH_USER=""
# tvheadend password of above user
TVH_PASS=""
# tvheadend http_root setting
TVH_HTTP_ROOT=""
```

Only the values which are different from the default values are required. For most people this will be a file with a single host name or host IP address.

```shell
TVH_HOST="my.tvheadend.server"
```

If you're running TvHeadend on the same machine, even an empty file (defaulting to `localhost`) should be sufficient.

#### VDR servicelist creation

If you're using VDR together with the Kodi addon xvdr, copy your `channels.conf` file to this folder.

#### Configuring which backgrounds to build

A file `backgrounds.conf` should be placed in this folder. If no file is found, the default file will be used. The default file is located at `build-source/config/backgrounds.conf` and is a good starting point: copy it to `build-input/` and uncomment the lines you want to build.

Syntax:

```
<resolution>;<resolution-padding>;<logotype>;<background>
```

The default configuration looks like this:

```shell
###########################################################
### Copy this file to the folder 'build-input'          ###
### Remove or comment the lines you don't want to build ###
###########################################################

# 70x53;62x45;dark;blue
# 70x53;62x45;dark;reflection
# 70x53;62x45;dark;transparent
# 70x53;62x45;dark;white
# 70x53;62x45;light;black
# 70x53;62x45;light;transparent

# 100x60;86x46;dark;blue
100x60;86x46;dark;reflection
100x60;86x46;dark;transparent
# 100x60;86x46;dark;white
# 100x60;86x46;light;black
100x60;86x46;light;transparent

# 220x132;190x102;dark;blue
220x132;190x102;dark;reflection
220x132;190x102;dark;transparent
# 220x132;220x132;dark;transparent
# 220x132;190x102;dark;white
# 220x132;190x102;light;black
220x132;190x102;light;transparent
# 220x132;220x132;light;transparent

# 256x256;226x226;light;transparent
# 256x256;226x226;dark;reflection
# 256x256;226x226;light;grey

# 400x170;370x140;dark;transparent

# 400x240;370x210;dark;blue
# 400x240;370x210;light;transparent
# 400x240;400x240;light;transparent

# 800x450;760x410;light;transparent
```

### ~/picons/build-output

This folder will contain the output from the build. Similar to the files [servicelist-enigma2-utf8snp.txt](resources/samples/servicelist-enigma2-utf8snp.txt), [servicelist-enigma2-snp.txt](resources/samples/servicelist-enigma2-snp.txt) and [servicelist-enigma2-srp.txt](resources/samples/servicelist-enigma2-srp.txt). The picon binaries are also saved in this folder.

If you build with `--name=`, an additional `servicelist-enigma2-<style>-<name>.txt` is written alongside the plain one, plus a `.filter` file recording which filter produced it - both stay behind so you can build several named packages without overwriting each other.

Possible output files and folders:

```yaml
binaries-utf8snp/
binaries-snp/
binaries-srp/
binaries-<style>-<name>/  # only when built with --name= or --indexname=
servicelist-enigma2-utf8snp.txt
servicelist-enigma2-snp.txt
servicelist-enigma2-srp.txt
servicelist-enigma2-srp-<name>.txt      # only when built with --name=
servicelist-enigma2-srp-<name>.txt.filter  # only when built with --name=
servicelist-tvheadend-filemode-snp.txt
servicelist-tvheadend-filemode-srp.txt
servicelist-tvheadend-servermode-snp.txt
servicelist-tvheadend-servermode-srp.txt
servicelist-vdr-snp.txt
servicelist-vdr-srp.txt
```

### ~/picons/build-source

This is where all the channel logos go and how they are linked to the serviceref or a simplified version of the name. Backgrounds and the default `backgrounds.conf` file (in `build-source/config/`) can also be found in this directory.

### ~/picons/resources

Some additional files.
