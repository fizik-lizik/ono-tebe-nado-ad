#!/usr/bin/env bash
# Bash 3.2 + Git. Update workflows in local and origin branches without pushing.
set -e
fail() {
    printf '%s\nОбратитесь в поддержку и передайте ссылку на ваш репозиторий.\nИли обновите YAML-файлы вручную по инструкции в сообщении.\n' "$*" >&2
    exit 1
}
normalize() {
    local name
    name=$(printf '%s' "$1" | LC_ALL=C tr '[:upper:]' '[:lower:]')
    name=${name%$'\r'}; name=${name#https://github.com/}; name=${name##*:}
    name=${name%/}; printf '%s' "${name%.git}"
}
excluded() {
    case "${1##*/}" in go-musthave-shortener-tpl|go-musthave-shortener-tpl-org) return 0 ;; esac
    return 1
}
# key | original names | source repository | branch
catalog() {
    cat <<'PROJECTS'
bad-server|bad-server|yandex-praktikum/bad-server|main
blog-customizer|blog-customizer|yandex-praktikum/blog-customizer|main
cloud-services-engineer-dbops-project|cloud-services-engineer-dbops-project|yandex-praktikum/cloud-services-engineer-dbops-project|main
express-mesto-gha-account|express-mesto-gha|yandex-praktikum/express-mesto-gha|main
film-react-nest|film-react-nest|yandex-praktikum/film-react-nest|main
go-magistr-lesson1-tpl|go-magistr-lesson1-tpl|yandex-praktikum/go-magistr-lesson1-tpl|main
go-magistr-lesson2-tpl|go-magistr-lesson2-tpl|yandex-praktikum/go-magistr-lesson2-tpl|main
go-musthave-devops-tpl|go-musthave-devops-tpl|yandex-praktikum/go-musthave-devops-tpl|main
go-musthave-devops-trainer|go-musthave-devops-trainer|yandex-praktikum/go-musthave-devops-trainer|main
go-musthave-diploma-tpl|go-musthave-diploma-tpl|yandex-praktikum/go-musthave-diploma-tpl|master
go-musthave-group-diploma-tpl|go-musthave-group-diploma-tpl|yandex-praktikum/go-musthave-group-diploma-tpl|master
go-musthave-metrics-tpl|go-musthave-metrics-tpl|yandex-praktikum/go-musthave-metrics-tpl|v2
go-musthave-shortener-trainer|go-musthave-shortener-trainer|yandex-praktikum/go-musthave-shortener-trainer|main
go-sprint-four|go-sprint-four|yandex-praktikum/go-sprint-four|main
go1fl-sprint6-final-tpl|go1fl-sprint6-final-tpl|yandex-praktikum/go1fl-sprint6-final-tpl|main
karty-podskazhut|karty-podskazhut|yandex-praktikum/karty-podskazhut|main
middle.messenger.praktikum.yandex-account|middle.messenger.praktikum.yandex|yandex-praktikum/middle.messenger.praktikum.yandex|main
nado_sdelat_idealno|nado_sdelat_idealno|yandex-praktikum/nado_sdelat_idealno|main
ono-tebe-nado|ono-tebe-nado|yandex-praktikum/ono-tebe-nado|main
ono-tebe-nado-ad|ono-tebe-nado-ad|yandex-praktikum/ono-tebe-nado-ad|main
ono-tebe-nado-fd|ono-tebe-nado-fd|yandex-praktikum/ono-tebe-nado-fd|main
ono-tebe-nado-vrstk|ono-tebe-nado-vrstk|yandex-praktikum/ono-tebe-nado-vrstk|main
posmotri-v-okno-ad|posmotri-v-okno-ad|yandex-praktikum/posmotri-v-okno-ad|main
posmotri-v-okno-fd|posmotri-v-okno-fd|yandex-praktikum/posmotri-v-okno-fd|main
posmotri_v_okno|posmotri_v_okno|yandex-praktikum/posmotri_v_okno|main
posmotri_v_okno-vrstk|posmotri_v_okno-vrstk|yandex-praktikum/posmotri_v_okno-vrstk|main
react-mesto-api-full-gha|react-mesto-api-full-gha|yandex-praktikum/react-mesto-api-full-gha|main
s-chistogo-lista|s-chistogo-lista|yandex-praktikum/s-chistogo-lista|main
sales-bonus|sales-bonus|yandex-praktikum/sales-bonus|main
slozhno-sosredotochitsya|slozhno-sosredotochitsya|yandex-praktikum/slozhno-sosredotochitsya|main
slozhno-sosredotochitsya-ad|slozhno-sosredotochitsya-ad|yandex-praktikum/slozhno-sosredotochitsya-ad|main
slozhno-sosredotochitsya-fd|slozhno-sosredotochitsya-fd|yandex-praktikum/slozhno-sosredotochitsya-fd|main
slozhno-sosredotochitsya-vrstk|slozhno-sosredotochitsya-vrstk|yandex-praktikum/slozhno-sosredotochitsya-vrstk|main
smart-table|smart-table|yandex-praktikum/smart-table|main
web-larek-express|web-larek-express|yandex-praktikum/web-larek-express|main
zakrivayuschiy-teg|zakrivayuschiy-teg|yandex-praktikum/zakrivayuschiy-teg|main
zakrivayuschiy-teg-ad|zakrivayuschiy-teg-ad|yandex-praktikum/zakrivayuschiy-teg-ad|main
zakrivayuschiy-teg-f|zakrivayuschiy-teg-f|yandex-praktikum/zakrivayuschiy-teg-f|main
zakrivayuschiy-teg-final|zakrivayuschiy-teg-final|yandex-praktikum/zakrivayuschiy-teg-final|main
PROJECTS
}
lookup() {
    local name key aliases repo branch match= count=0
    name=$(normalize "$1")
    [ -n "$name" ] && ! excluded "$name" || return 1
    while IFS='|' read -r key aliases repo branch; do
        if [ "$name" = "$key" ] || [ "$name" = "$(normalize "$repo")" ]; then
            printf '%s|%s|%s|%s' "$key" "$aliases" "$repo" "$branch"; return 0
        fi
        case ",$aliases," in *,"$name",*) match="$key|$aliases|$repo|$branch"; count=$((count + 1)) ;; esac
    done <<< "$(catalog)"
    [ "$count" -eq 1 ] || return 1
    printf '%s' "$match"
}
# Branch | workflow file | distinguishing line. Empty markers are explicit choices.
variants() {
    case "$1" in
        film-react-nest) cat <<'VARIANTS'
main|tests.yml|tests-back-to-the-film|name:[[:space:]]*Tests 14 sprint
feat/postgres|tests.yml|tests-migrate-db|name:[[:space:]]*Tests 15 sprint
feat/docker||
VARIANTS
            ;;
        web-larek-express) cat <<'VARIANTS'
main|tests.yml|(--project[=[:space:]]+|DEFAULT_MODE:[[:space:]]*)["']?base(["'[:space:]]|$)
admin|tests.yml|(--project[=[:space:]]+|DEFAULT_MODE:[[:space:]]*)["']?admin(["'[:space:]]|$)
VARIANTS
            ;;
        go-musthave-metrics-tpl) cat <<'VARIANTS'
v2|mertricstest.yml|[/]metricstest_v2([[:space:]]|$)
main|mertricstest.yml|container:[[:space:]]*golang:1[.]24([[:space:]]|$)
up_to_iter24|mertricstest.yml|TestIteration24
VARIANTS
            ;;
        go-musthave-devops-tpl) cat <<'VARIANTS'
main|devopstest.yml|container:[[:space:]]*golang:1[.]21([[:space:]]|$)
bbrodriges-patch-1||
bbrodriges-patch-2||
VARIANTS
            ;;
        go-musthave-shortener-trainer) cat <<'VARIANTS'
main||
profiletest|profiletest.yml|shortenerstress
VARIANTS
            ;;
        go-sprint-four) cat <<'VARIANTS'
main|autotest.yml|/main_test[.]go[[:space:]]+main_test[.]go([[:space:]]|$)
fix-lengthPool-name|autotest.yml|/main_test[.]go[[:space:]]+ftracker/main_test[.]go([[:space:]]|$)
remove-unused-const||
bbrodriges-patch-1||
bbrodriges-patch-2||
VARIANTS
            ;;
    esac
}
workflow_matches() {
    git cat-file blob "$1:$2" 2>/dev/null | awk -v pattern="$3" '/^[[:space:]]*#/ { next }
        tolower($0) ~ tolower(pattern) { found = 1 }
        END { exit !found }'
}
choose_branch() {
    local candidate file pattern answer match= count=0
    while IFS='|' read -r candidate file pattern; do
        if [ -n "$pattern" ] && workflow_matches "$2" ".github/workflows/$file" "$pattern"; then
            match=$candidate
            count=$((count + 1))
        fi
    done <<< "$1"
    if [ "$count" -eq 1 ]; then
        printf '%s' "$match"
        return
    fi
    printf 'Выберите ветку шаблона для варианта задания в %s:\n' "$3" >&2
    printf '%s\n' "$1" | cut -d'|' -f1 >&2
    printf 'Введите ветку шаблона: ' >&2
    read -r answer || return 1
    while IFS='|' read -r candidate file pattern; do
        if [ "$answer" = "$candidate" ]; then
            printf '%s' "$candidate"
            return
        fi
    done <<< "$1"
    return 1
}
root=$(git rev-parse --show-toplevel 2>/dev/null) || fail 'Откройте терминал в папке проекта.'
cd "$root"
origin=$(normalize "$(git remote get-url origin 2>/dev/null || :)")
excluded "$origin" && fail 'Для go-musthave-shortener-tpl обновление пока исключено.'
if ! row=$(lookup "$origin") && ! row=$(lookup "${origin##*/}"); then
    printf 'Не удалось определить проект. Встроенный список:\n' >&2
    catalog | cut -d'|' -f1 >&2
    printf 'Введите название проекта из урока: ' >&2
    read -r name || fail 'Не удалось определить проект.'
    row=$(lookup "$name") || fail 'Название не найдено или подходит нескольким вариантам.'
fi
IFS='|' read -r project aliases repo branch <<< "$row"
options=$(variants "$project")
temp=$(mktemp -d "${TMPDIR:-/tmp}/workflow-update.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
trap 'exit 130' HUP INT TERM
shopt -s nullglob dotglob
download_source() {
    local dir="$temp/templates/$1" file
    local -a files
    if [ ! -f "$dir/ready" ]; then
        rm -rf "$dir" || return 1
        mkdir -p "$(dirname "$dir")" || return 1
        (
            unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY
            unset GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_SHALLOW_FILE
            export GIT_TERMINAL_PROMPT=0
            git -c credential.helper= -c core.hooksPath=/dev/null clone -q --depth 1 --filter=blob:none \
                --single-branch --branch "$1" --no-checkout "https://github.com/$repo.git" "$dir" &&
            git -c credential.helper= -c core.hooksPath=/dev/null -C "$dir" checkout -q HEAD -- .github/workflows
        ) > "$temp/download.log" 2>&1 || return 1
        [ ! -L "$dir/.github" ] && [ ! -L "$dir/.github/workflows" ] &&
            [ -d "$dir/.github/workflows" ] || return 1
        files=("$dir/.github/workflows/"*)
        [ "${#files[@]}" -gt 0 ] || return 1
        for file in "${files[@]}"; do [ -f "$file" ] && [ ! -L "$file" ] || return 1; done
        touch "$dir/ready" || return 1
    fi
    printf '%s' "$dir/.github/workflows"
}
checkout_path() {
    local entry path=
    while IFS= read -r -d '' entry; do
        case "$entry" in
            'worktree '*) path=${entry#worktree } ;;
            "branch $1") printf '%s' "$path"; return ;;
        esac
    done < "$temp/worktrees"
}
notice() { printf '%s\n' "$*" >&2; }
commit_message='Update course workflows'
update_branch() {
    local ref=$1 local_tip=$2 remote_tip=$3 base=$2 label=${1#refs/heads/}
    local template=$branch dir entry file target mode blob tree old_tree commit checkout
    [ "$base" != '-' ] || base=$remote_tip
    git cat-file -e "$base^{commit}" 2>/dev/null || { notice "$label – не удалось получить ветку."; return 1; }
    for target in .github .github/workflows; do
        entry=$(git ls-tree "$base" -- "$target") || return 1
        case "$entry" in ''|'040000 '*) ;; *) notice "$label – $target не является обычной папкой."; return 1 ;; esac
    done
    if [ -n "$options" ]; then
        template=$(choose_branch "$options" "$base" "$label") || {
            notice "$label – вариант задания не определён."; return 1;
        }
    fi
    printf 'Источник для %s: https://github.com/%s (%s)\n' "$label" "$repo" "$template"
    dir=$(download_source "$template") || { notice "$label – не удалось скачать файлы workflow."; return 1; }

    # Prepare a commit without changing any checkout or its index.
    GIT_INDEX_FILE="$temp/index" git read-tree "$base" || return 1
    for file in "$dir/"*; do
        target=.github/workflows/${file##*/}
        entry=$(git ls-tree "$base" -- "$target") || return 1
        mode=${entry%% *}; mode=${mode:-100644}
        case "$mode" in 100644|100755) ;; *) notice "$label – $target не является обычным файлом."; return 1 ;; esac
        blob=$(git hash-object -w -- "$file") || return 1
        GIT_INDEX_FILE="$temp/index" git update-index --add --cacheinfo "$mode" "$blob" "$target" || return 1
    done
    while IFS= read -r -d '' target; do
        case "$target" in *.yml|*.yaml)
            if [ ! -e "$dir/${target##*/}" ] && workflow_matches "$base" "$target" 'yandex-practicum/'; then
                notice "$label – проверьте $target вручную: в файле остался старый адрес Yandex-Practicum."
                legacy=1
            fi ;;
        esac
    done < <(git ls-tree -rz --name-only "$base" -- .github/workflows/)
    tree=$(GIT_INDEX_FILE="$temp/index" git write-tree) || return 1
    old_tree=$(git rev-parse "$base^{tree}") || return 1
    if [ "$tree" = "$old_tree" ]; then
        if [ "$remote_tip" != "$base" ] && [ "$(git log -1 --format=%s "$base")" = "$commit_message" ]; then
            pending[${#pending[@]}]=$ref
        fi
        return 0
    fi
    commit=$(git -c commit.gpgsign=false commit-tree "$tree" -p "$base" -m "$commit_message") || return 1
    git worktree list --porcelain -z > "$temp/worktrees" || return 1
    checkout=$(checkout_path "$ref") || return 1
    if [ -n "$checkout" ]; then
        [ "$(git -C "$checkout" symbolic-ref -q HEAD)" = "$ref" ] &&
            [ "$(git -C "$checkout" rev-parse HEAD)" = "$base" ] &&
            git -c core.hooksPath=/dev/null -C "$checkout" merge --quiet --ff-only --no-autostash --no-overwrite-ignore "$commit" &&
            [ "$(git rev-parse "$ref")" = "$commit" ] || {
                notice "$label – не удалось применить изменения в рабочей папке. Проверьте несохранённые файлы workflow."; return 1;
            }
    else
        [ "$local_tip" != '-' ] || local_tip=''
        git update-ref -m "$commit_message" "$ref" "$commit" "$local_tip" || return 1
    fi
    updated=$((updated + 1))
    pending[${#pending[@]}]=$ref
}

git for-each-ref --format='%(refname)%09%(objectname)' refs/heads > "$temp/local"
: > "$temp/remote"
remote_read=yes
if [ -n "$origin" ] && ! GIT_TERMINAL_PROMPT=0 git ls-remote --heads origin > "$temp/remote" 2>/dev/null; then
    : > "$temp/remote"
    remote_read=no
    notice 'Не удалось прочитать origin. Обновляю локальные ветки. Проверьте доступ и запустите скрипт ещё раз.'
fi
awk 'FILENAME == ARGV[1] { loc[$1]=$2; refs[$1]=1; next }
     { rem[$2]=$1; refs[$2]=1 }
     END { for (ref in refs) print ref, (ref in loc ? loc[ref] : "-"), (ref in rem ? rem[ref] : "-") }' \
    "$temp/local" "$temp/remote" | LC_ALL=C sort > "$temp/branches"
[ -s "$temp/branches" ] || fail 'В репозитории нет веток с коммитами.'
missing=()
while read -r ref local_tip remote_tip; do
    if [ "$local_tip" = '-' ] && ! git cat-file -e "$remote_tip^{commit}" 2>/dev/null; then
        missing[${#missing[@]}]=$remote_tip
    fi
done < "$temp/branches"
if [ "${#missing[@]}" -gt 0 ]; then
    GIT_TERMINAL_PROMPT=0 git fetch --quiet --no-tags --no-write-fetch-head --refmap= origin "${missing[@]}" ||
        notice 'Некоторые ветки origin не скачались. Скрипт укажет их ниже.'
fi
pending=(); updated=0; failed=0; legacy=0
while read -r ref local_tip remote_tip <&3; do
    if ! update_branch "$ref" "$local_tip" "$remote_tip"; then
        failed=$((failed + 1))
        notice "Ветка ${ref#refs/heads/} пропущена."
    fi
done 3< "$temp/branches"
printf 'Локальных коммитов: %s. Пропущено веток: %s.\n' "$updated" "$failed"
if [ "${#pending[@]}" -gt 0 ] && [ -n "$origin" ]; then
    printf 'Чтобы отправить изменения на GitHub, выполните:\ngit push origin'
    for ref in "${pending[@]}"; do printf ' %q' "$ref"; done
    printf '\n'
elif [ "$failed" -eq 0 ] && [ "$updated" -eq 0 ] && [ "$legacy" -eq 0 ] && [ "$remote_read" = yes ]; then
    printf 'Workflow уже актуальны во всех проверенных ветках.\n'
fi
if [ "$failed" -gt 0 ]; then
    fail 'После устранения причин пропуска запустите скрипт ещё раз.'
fi
