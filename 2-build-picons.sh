#!/bin/bash

#####################
## Setup locations ##
#####################

location=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
temp=$(mktemp -d --suffix=.picons)
logfile=$(mktemp --suffix=.picons.log)
echo "$(date +'%H:%M:%S') - INFO: Log file located at: $logfile"

##########################################################################################
## --name=X : must match the name used in step 1.                                       ##
##                                                                                      ##
## Example - build the astra-1-and-2 package created in step 1:                         ##
##                                                                                      ##
## ./2-build-picons.sh srp --name=astra-1-and-2                                         ##
##                                                                                      ##
## Example - build from a named utf8snp index                                           ##
## (build-source/uk-roi_utf8snp.index):                                                 ##
##                                                                                      ##
## ./2-build-picons.sh utf8snp-full --indexname=uk-roi                                  ##
##                                                                                      ##
## Several utf8snp indexes merged into ONE package (the first one                       ##
## listed wins if a channel name is in more than one):                                  ##
##                                                                                      ##
## ./2-build-picons.sh utf8snp-full --indexname=uk-roi,germany                          ##
##                                                                                      ##
## Choose the package name yourself (default is the --indexname                         ##
## value, here it would be uk-roi-germany):                                             ##
##                                                                                      ##
## ./2-build-picons.sh utf8snp-full --indexname=uk-roi,germany --packagename=uk-de      ##
##                                                                                      ##
## Package selection flags (all optional):                                              ##
##                                                                                      ##
## --no-ipk       do not create ipk files                                               ##
## --no-hardlink  do not create hardlink tar file                                       ##
## --no-symlink   do not create symlink tar file                                        ##
## --ipk-only     only create ipk files                                                 ##
##                (= --no-hardlink --no-symlink)                                        ##
##########################################################################################

buildname=""
indexarg=""
packagearg=""
noipk="false"
nohardlink="false"
nosymlink="false"
args=()
for arg in "$@"; do
    case $arg in
        --name=*)      buildname=${arg#--name=} ;;
        --indexname=*) indexarg=${arg#--indexname=} ;;
        --packagename=*) packagearg=${arg#--packagename=} ;;
        --no-ipk)      noipk="true" ;;
        --no-hardlink) nohardlink="true" ;;
        --no-symlink)  nosymlink="true" ;;
        --ipk-only)    nohardlink="true"; nosymlink="true" ;;
        *)             args+=("$arg") ;;
    esac
done
set -- "${args[@]}"

## packagelabel is the name that goes into the package name, the version and the
## output folder. It is the --packagename if you gave one, otherwise the --indexname
## (or --name) with commas turned into hyphens, e.g. uk-roi,germany -> uk-roi-germany.
## Any other character that is not a letter, digit or hyphen also becomes a hyphen,
## because package names cannot contain underscores. Index file names are not changed.
packagelabel=${packagearg:-${indexarg:-$buildname}}
packagelabel=${packagelabel//[^A-Za-z0-9-]/-}

###########################
## Check path for spaces ##
###########################

if [[ $location == *" "* ]]; then
    echo "$(date +'%H:%M:%S') - ERROR: The path contains spaces, please move the repository to a path without spaces!"
    exit 1
fi

########################################################
## Search for required commands and exit if not found ##
########################################################

commands=( tar sed grep tr cat sort find mkdir rm cp mv ln readlink )
for i in ${commands[@]}; do
    if ! which $i &> /dev/null; then
        missingcommands="$i $missingcommands"
    fi
done
if [[ -z $missingcommands ]]; then
    echo "$(date +'%H:%M:%S') - INFO: All required commands are found!"
else
    echo "$(date +'%H:%M:%S') - ERROR: The following commands are not found: $missingcommands"
    exit 1
fi

if [[ $noipk == "true" ]]; then
    skipipk="true"
    echo "$(date +'%H:%M:%S') - INFO: Creation of ipk files skipped (--no-ipk)!"
elif which ar &> /dev/null; then
    skipipk="false"
    echo "$(date +'%H:%M:%S') - INFO: Creation of ipk files enabled!"
else
    skipipk="true"
    echo "$(date +'%H:%M:%S') - WARNING: Creation of ipk files disabled! Try installing: ar (found in package: binutils)"
fi

if [[ $nohardlink == "true" ]]; then
    echo "$(date +'%H:%M:%S') - INFO: Creation of hardlink tar files skipped!"
fi
if [[ $nosymlink == "true" ]]; then
    echo "$(date +'%H:%M:%S') - INFO: Creation of symlink tar files skipped!"
fi

if [[ $skipipk == "true" ]] && [[ $nohardlink == "true" ]] && [[ $nosymlink == "true" ]]; then
    echo "$(date +'%H:%M:%S') - ERROR: Nothing to build, every package type is disabled! (ipk needs: ar, found in package: binutils)"
    exit 1
fi

if which xz &> /dev/null; then
    compressor="xz -9 --extreme --memlimit=40%" ; ext="xz"
    echo "$(date +'%H:%M:%S') - INFO: Using xz as compression!"
elif which bzip2 &> /dev/null; then
    compressor="bzip2 -9" ; ext="bz2"
    echo "$(date +'%H:%M:%S') - INFO: Using bzip2 as compression!"
else
    echo "$(date +'%H:%M:%S') - ERROR: No archiver has been found! Try installing: xz (or: bzip2)"
    exit 1
fi

if which pngquant &> /dev/null; then
    pngquant="pngquant"
    echo "$(date +'%H:%M:%S') - INFO: Image compression enabled!"
else
    pngquant="cat"
    echo "$(date +'%H:%M:%S') - WARNING: Image compression disabled! Try installing: pngquant"
fi

if which convert &> /dev/null; then
    echo "$(date +'%H:%M:%S') - INFO: ImageMagick was found!"
else
    echo "$(date +'%H:%M:%S') - ERROR: ImageMagick was not found! Try installing: imagemagick"
    exit 1
fi

if [[ -f $location/build-input/svgconverter.conf ]]; then
    svgconverterconf=$location/build-input/svgconverter.conf
else
    echo "$(date +'%H:%M:%S') - WARNING: No \"svgconverter.conf\" file found in \"build-input\", using default file!"
    svgconverterconf=$location/build-source/config/svgconverter.conf
fi

if which inkscape &> /dev/null && [[ $(grep -v -e '^#' -e '^$' $svgconverterconf) = "inkscape" ]]; then
    svgconverter="inkscape -w 850 --without-gui --export-area-drawing --export-png="
    echo "$(date +'%H:%M:%S') - INFO: Using inkscape as svg converter!"
elif which rsvg-convert &> /dev/null && [[ $(grep -v -e '^#' -e '^$' $svgconverterconf) = "rsvg" ]]; then
    svgconverter="rsvg-convert -w 1000 --keep-aspect-ratio --output "
    echo "$(date +'%H:%M:%S') - INFO: Using rsvg as svg converter!"
else
    echo "$(date +'%H:%M:%S') - ERROR: SVG converter: $(grep -v -e '^#' -e '^$' $svgconverterconf), was not found!"
    exit 1
fi

#########################################################
## Ask the user whether to build SNP or SRP or UTF8SNP ##
#########################################################

if [[ -z $1 ]]; then
    echo "Which style are you going to build?"
    select choice in "Service Reference" "Service Reference (Full)" "UTF8 Service Name" "UTF8 Service Name (Full)" "Service Name (Being made redundant, please move to UTF8 Service Name)" "Service Name Full (Being made redundant, please move to UTF8 Service Name)"; do
        case $choice in
            "Service Reference" ) style=srp; break;;
            "Service Reference (Full)" ) style=srp-full; break;;
            "UTF8 Service Name" ) style=utf8snp; break;;
            "UTF8 Service Name (Full)" ) style=utf8snp-full; break;;
            "Service Name (Being made redundant, please move to UTF8 Service Name)" ) style=snp; break;;
            "Service Name Full (Being made redundant, please move to UTF8 Service Name)" ) style=snp-full; break;;
        esac
    done
else
    style=$1
fi

##########################################################################################
## --indexname chooses index files, and only works with utf8snp-full.                   ##
## --name is only for servicelist builds (it must match step 1).                        ##
## If the two are mixed up we stop with a message.                                      ##
##########################################################################################

if [[ -n $indexarg ]] && [[ $style != "utf8snp-full" ]]; then
    echo "$(date +'%H:%M:%S') - ERROR: --indexname only works with utf8snp-full"
    exit 1
fi
if [[ $style = "utf8snp-full" ]] && [[ -n $buildname ]]; then
    echo "$(date +'%H:%M:%S') - ERROR: utf8snp-full does not use --name, use --indexname=<name> to pick the index file"
    exit 1
fi

#############################################
## Check if previously chosen style exists ##
#############################################

if [[ ! $style = "srp-full" ]] && [[ ! $style = "snp-full" ]] && [[ ! $style = "utf8snp-full" ]]; then
    if [[ -n $buildname ]]; then
        namedfile=$location/build-output/servicelist-enigma2-$style-$buildname.txt
        if [[ ! -f $namedfile ]]; then
            echo "$(date +'%H:%M:%S') - ERROR: No servicelist named \"$buildname\" found for $style. Build it first with: ./1-build-servicelist.sh $style --name=$buildname <filter>"
            exit 1
        fi
    else
        for file in $location/build-output/servicelist-*-$style.txt ; do
            if [[ ! -f $file ]]; then
                echo "$(date +'%H:%M:%S') - ERROR: No $style servicelist has been found!"
                exit 1
            fi
        done
    fi
fi

##########################################################################################
## Check that the index files exist.                                                    ##
## --indexname=uk-roi means build-source/uk-roi_utf8snp.index                           ##
##########################################################################################

if [[ $style = "utf8snp-full" ]] && [[ -n $indexarg ]]; then
    IFS=',' read -ra indexnames <<< "$indexarg"
    for idx in "${indexnames[@]}"; do
        namedindex=$location/build-source/${idx}_utf8snp.index
        if [[ ! -f $namedindex ]]; then
            echo "$(date +'%H:%M:%S') - ERROR: Index file not found: $namedindex"
            exit 1
        fi
        echo "$(date +'%H:%M:%S') - INFO: Using index: ${idx}_utf8snp.index"
    done
fi

###########################################
## Cleanup binaries folder and re-create ##
###########################################

## packagestyle is the first part of the package name, e.g. utf8snp-full or srp.
## It is normally the same as the style you typed. The one difference: a build from
## named index files (--indexname) only uses part of the full index, so "full" is
## left out: utf8snp-uk-roi, not utf8snp-full-uk-roi.
packagestyle=$style
if [[ $style = "utf8snp-full" ]] && [[ -n $indexarg ]]; then packagestyle=utf8snp; fi

## Each named build gets its own output folder, so building one never deletes another
## (e.g. binaries-utf8snp-uk-roi-germany).
binaries=$location/build-output/binaries-$packagestyle${packagelabel:+-$packagelabel}
if [[ -d $binaries ]]; then rm -rf $binaries; fi
mkdir $binaries

##############################
## Determine version number ##
##############################

if [[ -d $location/.git ]] && which git &> /dev/null; then
    cd $location
    hash=$(git rev-parse --short HEAD)
    commitdate=$(date --utc --date=@$(git show -s --format=%ct $hash) +'%Y-%m-%d--%H-%M-%S')
    timestamp=$(date --utc --date=@$(git show -s --format=%ct $hash) +'%Y%m%d%H%M.%S')
else
    epoch="date --utc +%s"
    commitdate=$(date --utc --date=@$($epoch) +'%Y-%m-%d--%H-%M-%S')
    timestamp=$(date --utc --date=@$($epoch) +'%Y%m%d%H%M.%S')
fi
version=${packagelabel:+$packagelabel-}$commitdate
echo "$(date +'%H:%M:%S') - INFO: Version: $version"

#############################################
## Some basic checking of the source files ##
#############################################

if [[ $- == *i* ]]; then
    echo "$(date +'%H:%M:%S') - EXECUTING: Checking index"
    $location/resources/tools/check-index.sh $location/build-source srp
    $location/resources/tools/check-index.sh $location/build-source snp
    $location/resources/tools/check-index.sh $location/build-source utf8snp
    echo "$(date +'%H:%M:%S') - EXECUTING: Checking logos"
    $location/resources/tools/check-logos.sh $location/build-source/logos
fi

#####################
## Create symlinks ##
#####################

## A --name build uses its own named servicelist file. The -full styles read an
## index directly, so there is no servicelist to swap in.
plainfile=$location/build-output/servicelist-enigma2-$style.txt
if [[ -n $buildname ]] && [[ $style != *-full ]]; then
    namedfile=$location/build-output/servicelist-enigma2-$style-$buildname.txt
    if [[ -f $plainfile ]]; then
        restorefile=$(mktemp --suffix=.servicelist.bak)
        cp "$plainfile" "$restorefile"
        trap 'cp "$restorefile" "$plainfile"; rm -f "$restorefile"' EXIT
    else
        trap 'rm -f "$plainfile"' EXIT
    fi
    cp "$namedfile" "$plainfile"
fi

echo "$(date +'%H:%M:%S') - EXECUTING: Creating symlinks"
$location/resources/tools/create-symlinks.sh $location $temp $style $indexarg

####################################################################
## Start the actual conversion to picons and creation of packages ##
####################################################################

logocollection=$(grep -v -e '^#' -e '^$' $temp/create-symlinks.sh | sed -e 's/^.*logos\///g' -e 's/.png.*$//g' | sort -u )
logocount=$(echo "$logocollection" | wc -l)
mkdir -p $temp/cache

if [[ -f $location/build-input/backgrounds.conf ]]; then
    backgroundsconf=$location/build-input/backgrounds.conf
else
    echo "$(date +'%H:%M:%S') - WARNING: No \"backgrounds.conf\" file found in \"build-input\", using default file!"
    backgroundsconf=$location/build-source/config/backgrounds.conf
fi

grep -v -e '^#' -e '^$' $backgroundsconf | while read lines ; do
    currentlogo=""
    OLDIFS=$IFS
    IFS=";"
    line=($lines)
    IFS=$OLDIFS
    resolution=${line[0]}
    resize=${line[1]}
    type=${line[2]}
    background=${line[3]}
    tag=$2
    ## the label goes after the style, so named packages never share a name with the plain ones
    packagenamenoversion=$packagestyle${packagelabel:+-$packagelabel}$tag.$resolution-$resize.$type.on.$background
    packagename=$packagestyle${packagelabel:+-$packagelabel}$tag.$resolution-$resize.$type.on.${background}_${version}
    mkdir -p $temp/package/picon/logos
    echo "$(date +'%H:%M:%S') - EXECUTING: Creating picons: $packagenamenoversion"
    echo "$logocollection" | while read logoname ; do
        ((currentlogo++))
        if [[ $- == *i* ]]; then
            echo -ne "  Converting logo: $currentlogo/$logocount"\\r
        fi

        # Determine the logo type with fallbacks
        if [[ $type == "white" ]]; then
            if [[ -f $location/build-source/logos/$logoname.white.png ]] || [[ -f $location/build-source/logos/$logoname.white.svg ]]; then
                logotype=white
            elif [[ -f $location/build-source/logos/$logoname.light.png ]] || [[ -f $location/build-source/logos/$logoname.light.svg ]]; then
                logotype=light
            else
                logotype=default
            fi
        elif [[ $type == "light" ]]; then
            if [[ -f $location/build-source/logos/$logoname.light.png ]] || [[ -f $location/build-source/logos/$logoname.light.svg ]]; then
                logotype=light
            else
                logotype=default
            fi
        elif [[ $type == "dark" ]]; then
            if [[ -f $location/build-source/logos/$logoname.dark.png ]] || [[ -f $location/build-source/logos/$logoname.dark.svg ]]; then
                logotype=dark
            else
                logotype=default
            fi
        else
            logotype=default
        fi

        echo $logoname.$logotype >> $logfile

        if [[ -f $location/build-source/logos/$logoname.$logotype.svg ]]; then
            logo=$temp/cache/$logoname.$logotype.png
            if [[ ! -f $logo ]]; then
                $svgconverter$logo $location/build-source/logos/$logoname.$logotype.svg 2>> $logfile >> $logfile
            fi
        else
            logo=$location/build-source/logos/$logoname.$logotype.png
        fi

        convert $location/build-source/backgrounds/$resolution/$background.png \( $logo -background none -bordercolor none -border 100 -trim -border 1% -resize $resize -gravity center -extent $resolution +repage \) -layers merge - 2>> $logfile | $pngquant - 2>> $logfile > $temp/package/picon/logos/$logoname.png
    done

    echo "$(date +'%H:%M:%S') - EXECUTING: Creating binary packages: $packagenamenoversion"
    $temp/create-symlinks.sh
    find $temp/package -exec touch --no-dereference -t $timestamp {} \;

    if [[ $skipipk = "false" ]]; then
        mkdir $temp/package/CONTROL ; cat > $temp/package/CONTROL/control <<-EOF
Package: enigma2-plugin-picons-$packagenamenoversion
Version: $version
Section: base
Architecture: all
Maintainer: https://github.com/picons
Source: https://github.com/picons
Description: $packagenamenoversion
OE: enigma2-plugin-picons-$packagenamenoversion
HomePage: https://github.com/picons
License: unknown
Priority: optional
EOF
        if [[ -z $packagelabel ]] && { [[ "$style" == "utf8snp" ]] || [[ "$style" == "utf8snp-full" ]]; }; then
            echo "Provides: enigma2-plugin-picons-snp-${packagenamenoversion:8}" >> $temp/package/CONTROL/control
            echo "Replaces: enigma2-plugin-picons-snp-${packagenamenoversion:8}" >> $temp/package/CONTROL/control
            echo "Conflicts: enigma2-plugin-picons-snp-${packagenamenoversion:8}" >> $temp/package/CONTROL/control
        fi
        touch --no-dereference -t $timestamp $temp/package/CONTROL/control
        $location/resources/tools/ipkg-build.sh -o root -g root $temp/package $binaries >> $logfile
    fi

    mv $temp/package/picon $temp/package/$packagename

    if [[ $nohardlink = "false" ]]; then
        tar --dereference --owner=root --group=root -cf - --exclude=logos --exclude='*%*' --directory=$temp/package $packagename | $compressor 2>> $logfile > $binaries/$packagename.hardlink.tar.$ext
    fi
    if [[ $nosymlink = "false" ]]; then
        tar --owner=root --group=root -cf - --directory=$temp/package $packagename | $compressor 2>> $logfile > $binaries/$packagename.symlink.tar.$ext
    fi

    find $binaries -exec touch -t $timestamp {} \;
    rm -rf $temp/package
done

######################################
## Cleanup temporary files and exit ##
######################################

if [[ -d $temp ]]; then rm -rf $temp; fi
echo "$(date +'%H:%M:%S') - INFO: Finished building $packagestyle${packagelabel:+-$packagelabel}!"
exit 0
