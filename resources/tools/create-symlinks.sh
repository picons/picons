#!/bin/bash

location=$1
temp=$2
style=$3
indexarg=$4

echo "#!/bin/sh" > $temp/create-symlinks.sh
chmod 755 $temp/create-symlinks.sh

##############################################################
## Create symlinks for SNP & SRP using servicelist ##
##############################################################
if [[ $style = "snp" ]] || [[ $style = "srp" ]]; then
    cat $location/build-output/servicelist-*-$style.txt | sed 's/\r//' | tr -d [:blank:] | tr -d '*' | while read line ; do
        IFS="|"
        line_data=($line)
        serviceref=${line_data[0]}
        link_srp=${line_data[2]}
        link_snp=${line_data[3]}

        IFS="="
        link_srp=($link_srp)
        logo_srp=${link_srp[1]}
        link_snp=($link_snp)
        logo_snp=${link_snp[1]}
        snpname=${link_snp[0]}

        if [[ ! $logo_srp = "--------" ]]; then
            echo "ln -s -f 'logos/$logo_srp.png' '$temp/package/picon/$serviceref.png'" >> $temp/create-symlinks.sh
        fi

        if [[ $style = "snp" ]] && [[ ! $logo_snp = "--------" ]]; then
            echo "ln -s -f 'logos/$logo_snp.png' '$temp/package/picon/$snpname.png'" >> $temp/create-symlinks.sh
        fi
    done
fi

##############################################################
## Create symlinks for UTF8SNP using servicelist ##
##############################################################
if [[ $style = "utf8snp" ]]; then
    for servicelist in $location/build-output/servicelist-*-$style.txt ; do
        # TVHeadend uses %U (UTF-8 URL-encoded) picon filenames, so we need extra URL-encoded symlinks
        [[ $servicelist == *"tvheadend"* ]] && is_tvheadend=true || is_tvheadend=false

        while read line ; do
            IFS="|"
            line_data=($line)
            serviceref=$(echo "${line_data[0]}" | tr -d [:blank:])
            link_srp=$(echo "${line_data[2]}" | tr -d [:blank:])

            IFS="="
            link_srp=($link_srp)
            logo_srp=${link_srp[1]}

            # for utf8snp we split on last occurance of = because the channel name may contain =, and that is valid
            # column 4 is read without stripping blanks to preserve spaces in utf8snpname
            link_utf8snp=$(echo "${line_data[3]}" | sed 's/^[[:blank:]]*//' | sed 's/[[:blank:]]*$//')
            split_char="="
            logo_utf8snp="${link_utf8snp##*${split_char}}"
            utf8snpname_raw=${link_utf8snp%${split_char}*}  # raw name for URL encoding
            utf8snpname=`echo "$utf8snpname_raw" | sed "s/'/'\"'\"'/g"`  # escape single quotes for shell output

            if [[ ! $logo_srp = "--------" ]]; then
                echo "ln -s -f 'logos/$logo_srp.png' '$temp/package/picon/$serviceref.png'" >> $temp/create-symlinks.sh
            fi

            if [[ ! $logo_utf8snp = "--------" ]]; then
                echo "ln -s -f 'logos/$logo_utf8snp.png' '$temp/package/picon/$utf8snpname.png'" >> $temp/create-symlinks.sh
                # TVHeadend uses %U (UTF-8 URL-encoded) picon filenames, create an additional symlink to match
                if [[ $is_tvheadend = true ]]; then
                    urlencoded_name=$(python3 -c "import urllib.parse,unicodedata,sys; print(urllib.parse.quote(unicodedata.normalize('NFC', sys.argv[1]), safe=''))" "$utf8snpname_raw")
                    if [[ ! "$urlencoded_name" = "$utf8snpname_raw" ]]; then
                        urlencoded_name_escaped=$(echo "$urlencoded_name" | sed "s/'/'\"'\"'/g")
                        echo "ln -s -f 'logos/$logo_utf8snp.png' '$temp/package/picon/$urlencoded_name_escaped.png'" >> $temp/create-symlinks.sh
                    fi
                fi
            fi
        done < <(sed 's/\r//' "$servicelist" | tr -d '*')
    done
fi

##########################################
## Create symlinks using only snp-index ##
##########################################
if [[ $style = "snp-full" ]]; then
    sed '1!G;h;$!d' $location/build-source/snp.index | while read line ; do
        IFS="="
        link_snp=($line)
        logo_snp=${link_snp[1]}
        snpname=${link_snp[0]}

        if [[ $snpname == *"_"* ]]; then
            echo "ln -s -f 'logos/$logo_snp.png' '$temp/package/picon/1_0_1_"$snpname"_0_0_0.png'" >> $temp/create-symlinks.sh
        else
            echo "ln -s -f 'logos/$logo_snp.png' '$temp/package/picon/$snpname.png'" >> $temp/create-symlinks.sh
        fi
    done
fi

##########################################
## Create symlinks using only srp-index ##
##########################################
if [[ $style = "srp-full" ]]; then
    sed '1!G;h;$!d' $location/build-source/srp.index | while read line ; do
        IFS="="
        link_srp=($line)
        logo_srp=${link_srp[1]}
        unique_id=${link_srp[0]}

        echo "ln -s -f 'logos/$logo_srp.png' '$temp/package/picon/1_0_1_"$unique_id"_0_0_0.png'" >> $temp/create-symlinks.sh
    done
fi

##########################################################################################
## Create symlinks using only utf8snp-index                                             ##
## Optional 4th argument: which index to use, e.g. uk-roi reads uk-roi_utf8snp.index.   ##
## Several names separated by commas are merged, e.g. uk-roi,germany.                   ##
## If a channel name is in more than one file, the first one listed wins.               ##
##########################################################################################
if [[ $style = "utf8snp-full" ]]; then
    indexfiles=()
    if [[ -z $indexarg ]]; then
        indexfiles+=("$location/build-source/utf8snp.index")
    else
        IFS=',' read -ra indexnames <<< "$indexarg"
        for indexname in "${indexnames[@]}"; do
            indexfiles+=("$location/build-source/${indexname}_utf8snp.index")
        done
    fi
    ## Join the index files (adding a newline after any file that lacks one) and read the
    ## whole list backwards. Each link overwrites an earlier one with the same name, so the
    ## first index listed is linked last and wins.
    sed -s -e '$a\' "${indexfiles[@]}" | sed '1!G;h;$!d' | while read line ; do
        # for utf8snp we split on last occurance of = because the channel name may contain =, and that is valid
        split_char="="
        logo_utf8snp="${line##*${split_char}}"
        utf8snpname=`echo "${line%${split_char}*}" | sed "s/'/'\"'\"'/g"`  # escape single quotes

        if [[ $utf8snpname =~ ^[0-9A-F]+[_][0-9A-F]+[_][0-9A-F]+[_][0-9A-F]+$ ]]; then
            echo "ln -s -f 'logos/$logo_utf8snp.png' '$temp/package/picon/1_0_1_"$utf8snpname"_0_0_0.png'" >> $temp/create-symlinks.sh
        else
            echo "ln -s -f 'logos/$logo_utf8snp.png' '$temp/package/picon/$utf8snpname.png'" >> $temp/create-symlinks.sh
        fi
    done
fi
