#!/bin/bash

source database.sh
source table.sh
source sql_mode.sh

DB_PATH="./"

sql_mode_gui() {
    while true; do
        sql=$(zenity --entry \
            --title="💻 SQL Mode" \
            --width=500 \
            --text="Enter SQL command (or EXIT):")

        [[ -z "$sql" ]] && continue
        [[ "${sql^^}" == "EXIT" ]] && break

        sql="${sql%;}"
        sql_upper="${sql^^}"

        if [[ "$sql_upper" =~ ^CREATE[[:space:]]+TABLE ]]; then
            output=$(sql_create_table "$sql" 2>&1)

        elif [[ "$sql_upper" =~ ^INSERT[[:space:]]+INTO ]]; then
            output=$(sql_insert "$sql" 2>&1)

        elif [[ "$sql_upper" =~ ^SELECT ]]; then
            output=$(sql_select "$sql" 2>&1)

        elif [[ "$sql_upper" =~ ^UPDATE ]]; then
            output=$(sql_update "$sql" 2>&1)

        elif [[ "$sql_upper" =~ ^DELETE ]]; then
            output=$(sql_delete "$sql" 2>&1)

        else
            output="Unsupported SQL syntax."
        fi

        zenity --info \
            --width=550 --height=350 \
            --title="SQL Output" \
            --text="$output"
    done
}

welcome_screen() {
    zenity --info --title="✨ Welcome to Mini DBMS ✨" \
        --width=450 --height=350 \
        --text="💾 Mini Bash Database Management System

Welcome! 🎀"
}

main_menu_gui() {
    while true; do
        choice=$(zenity --list \
            --title="💻 Bash DBMS Main Menu" \
            --width=400 --height=360 \
            --column="Select an option" \
            "🆕 Create Database" \
            "📂 List Databases" \
            "🔗 Connect to Database" \
            "🗑️ Drop Database" \
            "🚪 Exit")

        case "$choice" in
            "🆕 Create Database") gui_create_database ;;
            "📂 List Databases") gui_list_databases ;;
            "🔗 Connect to Database") gui_connect_database ;;
            "🗑️ Drop Database") gui_drop_database ;;
            "🚪 Exit") exit ;;
        esac
    done
}

gui_create_database() {
    db=$(zenity --entry --title="🆕 Create Database" --text="Enter database name:")
    [ -z "$db" ] && return

    echo "$db" | grep -Eq '^[a-zA-Z_][a-zA-Z0-9_]*$' || {
        zenity --error --text="❌ Invalid database name!"
        return
    }

    mkdir -p "$DB_PATH/$db"
    zenity --info --text="✅ Database '$db' created successfully."
}

gui_list_databases() {
    shopt -s nullglob
    dbs=("$DB_PATH"*/)
    shopt -u nullglob
    
    [ ${#dbs[@]} -eq 0 ] && {
        zenity --warning --text="⚠️ No databases found."
        return
    }

    list=""
    for d in "${dbs[@]}"; do
        list+="• $(basename "$d")\n"
    done

    zenity --info --width=350 --height=300 \
        --title="📂 Databases" --text="$list"
}

gui_drop_database() {
    db=$(zenity --entry --title="🗑️ Drop Database" --text="Enter database name:")
    [ -z "$db" ] && return

    [ ! -d "$DB_PATH/$db" ] && {
        zenity --error --text="❌ Database not found."
        return
    }

    zenity --question --text="⚠️ Delete '$db' permanently?" || return

    rm -r "$DB_PATH/$db"
    zenity --info --text="🗑️ Database '$db' deleted."
}

gui_connect_database() {
    db=$(zenity --entry --title="🔗 Connect to Database" --text="Enter database name:")
    [ -z "$db" ] && return

    if [ -d "$DB_PATH/$db" ]; then
        (
            cd "$DB_PATH/$db" || exit
            table_menu_gui
        )
    else
        zenity --error --text="❌ Database not found!"
    fi
}

table_menu_gui() {
    while true; do
        choice=$(zenity --list \
            --title="📋 Table Menu" \
            --width=420 --height=450 \
            --column="Action" \
            "🆕 Create Table" \
            "📂 List Tables" \
            "🗑️ Drop Table" \
            "➕ Insert Into Table" \
            "🔍 Select From Table" \
            "❌ Delete From Table" \
            "✏️ Update Table" \
            "📝 SQL Mode" \
            "⬅️ Back")

        case "$choice" in
            "🆕 Create Table") create_table_gui ;;
            "📂 List Tables") gui_list_tables ;;
            "🗑️ Drop Table") gui_drop_table ;;
            "➕ Insert Into Table") insert_row_gui ;;
            "🔍 Select From Table") select_rows_gui ;;
            "❌ Delete From Table") delete_row_gui ;;
            "✏️ Update Table") update_row_gui ;;
            "📝 SQL Mode") sql_mode_gui ;;   
            "⬅️ Back") break ;;
        esac
    done
}


gui_list_tables() {
    tlist=$(ls *.meta 2>/dev/null | sed 's/.meta$//')
    [ -z "$tlist" ] && {
        zenity --info --text="⚠️ No tables found."
        return
    }
    zenity --info --text="$tlist"
}

gui_drop_table() {
    t=$(zenity --entry --title="🗑️ Drop Table" --text="Enter table name:")
    [ -z "$t" ] && return
    [ ! -f "$t.meta" ] && { zenity --error --text="❌ Table not found."; return; }
    rm "$t.meta" "$t.data"
    zenity --info --text="🗑️ Table deleted."
}

create_table_gui() {
    tname=$(zenity --entry --title="Create Table" --text="Table name:")
    [ -z "$tname" ] && return

    cols=$(zenity --entry --title="Columns" --text="Number of columns:")
    [[ ! "$cols" =~ ^[1-9][0-9]*$ ]] && { zenity --error --text="Invalid column number."; return; }

    touch "$tname.meta" "$tname.data"
    pk_set=0

    for ((i=1;i<=cols;i++)); do
        col=$(zenity --entry --title="Column $i" --text="Column name:")
        dtype=$(zenity --list --title="Datatype" --column="Type" INT FLOAT TEXT BOOL)

        if [[ $pk_set -eq 0 ]]; then
            zenity --question --text="Make '$col' PRIMARY KEY?" && {
                pk="yes"; pk_set=1;
            } || pk="no"
        else
            pk="no"
        fi

        echo "$col:$dtype:$pk" >> "$tname.meta"
    done

    zenity --info --text="Table '$tname' created."
}

insert_row_gui() {
    t=$(zenity --entry --title="Insert Row" --text="Table name:")
    [ ! -f "$t.meta" ] && { zenity --error --text="Table not found."; return; }

    mapfile -t cols < "$t.meta"
    pk_index=-1

    # detect pk
    for i in "${!cols[@]}"; do
        IFS=':' read -r cname ctype pk <<< "${cols[$i]}"
        [[ "$pk" == "yes" ]] && pk_index=$i
    done

    row=()

    for i in "${!cols[@]}"; do
        IFS=':' read -r cname ctype pk <<< "${cols[$i]}"

        while true; do
            val=$(zenity --entry --title="Insert Value" --text="$cname ($ctype):")

            case "$ctype" in
                INT)   [[ "$val" =~ ^-?[0-9]+$ ]] || { zenity --error --text="Invalid INT"; continue; } ;;
                FLOAT) [[ "$val" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || { zenity --error --text="Invalid FLOAT"; continue; } ;;
                BOOL)  [[ "$val" =~ ^(true|false|0|1)$ ]] || { zenity --error --text="Invalid BOOL"; continue; } ;;
                TEXT)  [[ -n "$val" ]] || { zenity --error --text="Empty TEXT not allowed"; continue; } ;;
            esac

            # PK check
            if [[ "$i" == "$pk_index" ]]; then
                if grep -q "^$val:" "$t.data"; then
                    zenity --error --text="❌ Duplicate primary key!"
                    continue
                fi
            fi

            row+=("$val")
            break
        done
    done

    IFS=:; echo "${row[*]}" >> "$t.data"
    zenity --info --text="Row inserted."
}

select_rows_gui() {
    t=$(zenity --entry --title="Select" --text="Table name:")
    [ ! -f "$t.data" ] && { zenity --error --text="Table not found."; return; }

    zenity --text-info --width=450 --height=400 \
        --title="Table Data" \
        --filename="$t.data"
}

delete_row_gui() {
    t=$(zenity --entry --title="Delete" --text="Table:")
    [ ! -f "$t.data" ] && { zenity --error --text="Not found."; return; }

    pk=$(zenity --entry --title="Delete" --text="Primary key value (empty = ALL):")

    if [ -z "$pk" ]; then
        > "$t.data"
        zenity --info --text="All rows deleted."
    else
        grep -v "^$pk:" "$t.data" > "$t.tmp"
        mv "$t.tmp" "$t.data"
        zenity --info --text="Row deleted."
    fi
}

update_row_gui() {
    t=$(zenity --entry --title="Update" --text="Table:")
    [ ! -f "$t.data" ] && { zenity --error --text="Not found."; return; }

    pk=$(zenity --entry --title="Update" --text="Enter PK:")
    old=$(grep "^$pk:" "$t.data")

    [ -z "$old" ] && { zenity --error --text="Row not found."; return; }

    mapfile -t meta < "$t.meta"
    IFS=':' read -r -a row <<< "$old"

    col=$(zenity --list --title="Column" --column="Columns" "${meta[@]}")
    
    idx=$(grep -n "$col" "$t.meta" | cut -d: -f1)
    idx=$((idx-1))

    new=$(zenity --entry --title="New Value" --text="Enter new value:")

    row[$idx]="$new"
    new_row=$(IFS=:; echo "${row[*]}")
    sed -i "s/^$pk:.*/$new_row/" "$t.data"

    zenity --info --text="Updated."
}

welcome_screen
main_menu_gui
