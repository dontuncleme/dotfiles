# ard <url>: pick folder, file name and connections in a menu, then download with aria2
ard() {
	local url=$1 dir name connections
	local -a out

	if [[ -z $url ]]; then
		echo "usage: ard <url>" >&2

		return 1
	fi

	if [[ $url == magnet:* || $url == *.torrent ]]; then
		echo "ard: torrents are not supported" >&2

		return 1
	fi

	dir=$(gum input --header "Folder" --value "$HOME/Downloads") || return
	name=$(gum input --header "File name" --placeholder "leave empty to use the name from the server") || return
	connections=$(gum choose --header "Connections" 16 8 4 1) || return

	[[ -n $name ]] && out=(-o "$name")

	aria2c -x "$connections" -s "$connections" -d "${dir/#\~/$HOME}" "${out[@]}" "$url"
}
