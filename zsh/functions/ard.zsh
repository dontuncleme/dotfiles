# ard [url]: pick folder, file name and connections in a menu, then download with aria2
ard() {
	local url=$1 dir name connections
	local -a out

	if [[ -z $url ]]; then
		url=$(gum input --char-limit 0 --header "File link" --placeholder "https://") || return
		[[ -n $url ]] || return 1
	fi

	if [[ $url == magnet:* || $url == *.torrent ]]; then
		echo "ard: torrents are not supported" >&2

		return 1
	fi

	dir=$(gum input --header "Folder" --value "$HOME/Downloads") || return
	name=$(gum input --header "File name" --placeholder "leave empty to use the name from the server") || return
	connections=$(gum choose --header "Connections" 16 8 4 1) || return

	[[ -n $name ]] && out=(-o "$name")

	# a plain link can still serve a .torrent or metalink file, and aria2 would start a BitTorrent download from it
	aria2c --follow-torrent=false --follow-metalink=false -x "$connections" -s "$connections" -d "${dir/#\~/$HOME}" "${out[@]}" "$url"
}
