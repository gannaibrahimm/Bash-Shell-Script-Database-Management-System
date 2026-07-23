#!/bin/bash

sql_mode() {
echo "======= SQL MODE ======="
echo "Type EXIT; to leave SQL mode."
echo "Examples:"
echo "  CREATE TABLE users (id INT PRIMARY KEY, name TEXT, age INT);"
echo "  INSERT INTO users (id, name, age) VALUES (1, \"Ali\", 22);"
echo "  SELECT * FROM users;"
echo "  SELECT name, age FROM users WHERE id = 1;"
echo "  UPDATE users SET age = 25 WHERE id = 1;"
echo "  DELETE FROM users WHERE id = 1;"
echo "========================="

    while true; do
        read -p "SQL> " sql
        [[ "$sql" == "" ]] && continue

        sql="${sql%;}"                 # remove semicolon
        sql_upper="${sql^^}"           # uppercase version

        if [[ "$sql_upper" == "EXIT" ]]; then
            break
        fi

        if [[ "$sql_upper" =~ ^CREATE[[:space:]]+TABLE ]]; then
            sql_create_table "$sql"

        elif [[ "$sql_upper" =~ ^INSERT[[:space:]]+INTO ]]; then
            sql_insert "$sql"

        elif [[ "$sql_upper" =~ ^SELECT ]]; then
            sql_select "$sql"

        elif [[ "$sql_upper" =~ ^UPDATE ]]; then
            sql_update "$sql"

        elif [[ "$sql_upper" =~ ^DELETE ]]; then
            sql_delete "$sql"

        else
            echo "Unsupported SQL syntax."
        fi
    done
}

sql_create_table() {
    local sql="$1"
    tname=$(echo "$sql" | awk '{print $3}')
    defs=$(echo "$sql" | sed -n 's/.*(\(.*\)).*/\1/p')

    IFS=',' read -ra parts <<< "$defs"

    touch "$tname.meta"
    touch "$tname.data"

    for def in "${parts[@]}"; do
        def=$(echo "$def" | xargs)
        col_name=$(echo "$def" | awk '{print $1}')
        col_type=$(echo "$def" | awk '{print $2}')

        if [[ "$def" =~ PRIMARY[[:space:]]+KEY ]]; then
            pk="yes"
        else
            pk="no"
        fi

        echo "$col_name:$col_type:$pk" >> "$tname.meta"
    done
    echo "SQL: Table '$tname' created."
}

sql_insert() {
    local sql="$1"

    tname=$(echo "$sql" | awk '{print $3}')

    cols=$(echo "$sql" | sed -E 's/.*\(([^)]*)\)[[:space:]]+[Vv][Aa][Ll][Uu][Ee][Ss].*/\1/')
    vals=$(echo "$sql" | sed -E 's/.*[Vv][Aa][Ll][Uu][Ee][Ss][[:space:]]*\(([^)]*)\).*/\1/')

    IFS=',' read -ra col_list <<< "$cols"
    IFS=',' read -ra val_list <<< "$vals"

    for i in "${!val_list[@]}"; do
        val_list[$i]=$(echo "${val_list[$i]}" | sed 's/"//g' | xargs)
    done

    mapfile -t meta < "$tname.meta"

    pk_index=-1
    for i in "${!meta[@]}"; do
        pk_flag=$(echo "${meta[$i]}" | cut -d: -f3)
        if [[ "$pk_flag" == "yes" ]]; then
            pk_index=$i
            break
        fi
    done

    if [[ $pk_index -ge 0 ]]; then
        pk_value="${val_list[$pk_index]}"

        if grep -q "^$pk_value:" "$tname.data"; then
            echo "SQL Error: Duplicate PRIMARY KEY '$pk_value'."
            return
        fi
    fi

    row=""
    for v in "${val_list[@]}"; do
        [[ -z "$row" ]] && row="$v" || row="$row:$v"
    done

    echo "$row" >> "$tname.data"
    echo "SQL: 1 row inserted."
}


sql_select() {
    local sql="$1"
    local sql_upper="${sql^^}"

    tname=$(echo "$sql" | sed -E 's/.*[Ff][Rr][Oo][Mm][[:space:]]+([A-Za-z_][A-Za-z0-9_]*).*/\1/')
    if [[ -z "$tname" ]]; then
        echo "Unable to detect table name."
        return
    fi

    if [[ "$sql_upper" =~ WHERE ]]; then
        pk_val=$(echo "$sql" | sed -E 's/.*[Ww][Hh][Ee][Rr][Ee][[:space:]]*[^=]*=\s*//')
        pk_val=$(echo "$pk_val" | xargs)
    else
        pk_val=""
    fi

    mapfile -t meta < "$tname.meta"

    declare -a col_names
    for i in "${!meta[@]}"; do
        col_names[$i]=$(echo "${meta[$i]}" | cut -d: -f1)
    done

    # SELECT * 
    if [[ "$sql_upper" =~ \* ]]; then
        while IFS=: read -r -a row; do
            [[ -n "$pk_val" && "${row[0]}" != "$pk_val" ]] && continue
            echo "${row[@]}"
        done < "$tname.data"
        return
    fi

    # SELECT col1, col2
    col_part=$(echo "$sql" | sed -E 's/[Ss][Ee][Ll][Ee][Cc][Tt][[:space:]]+(.*)[Ff][Rr][Oo][Mm].*/\1/')
    IFS=',' read -ra wanted <<< "$col_part"

    declare -a col_indexes

    for w in "${wanted[@]}"; do
        w=$(echo "$w" | xargs)
        found=0
        for i in "${!col_names[@]}"; do
            if [[ "$w" == "${col_names[$i]}" ]]; then
                col_indexes+=("$i")
                found=1
                break
            fi
        done
        [[ $found -eq 0 ]] && echo "Column '$w' does not exist." && return
    done

    while IFS=: read -r -a row; do
        [[ -n "$pk_val" && "${row[0]}" != "$pk_val" ]] && continue
        for idx in "${col_indexes[@]}"; do
            echo -n "${row[$idx]} "
        done
        echo
    done < "$tname.data"
}

sql_delete() {
    local sql="$1"
    tname=$(echo "$sql" | awk '{print $3}')

    pk_val=$(echo "$sql" | sed -E 's/.*[Ww][Hh][Ee][Rr][Ee][[:space:]]*[^=]*=\s*//' | xargs)

    if [[ -n "$pk_val" ]]; then
        grep -v "^$pk_val:" "$tname.data" > "$tname.tmp"
        mv "$tname.tmp" "$tname.data"
        echo "SQL: Row deleted."
    else
        > "$tname.data"
        echo "SQL: All rows deleted."
    fi
}

sql_update() {
    local sql="$1"

    tname=$(echo "$sql" | awk '{print $2}')

    set_expr=$(echo "$sql" | sed -E 's/.*[Ss][Ee][Tt][[:space:]]*(.*)[Ww][Hh][Ee][Rr][Ee].*/\1/')
    col=$(echo "$set_expr" | cut -d= -f1 | xargs)
    val=$(echo "$set_expr" | cut -d= -f2 | xargs | sed 's/"//g')

    pk_val=$(echo "$sql" | sed -E 's/.*[Ww][Hh][Ee][Rr][Ee][[:space:]]*[^=]*=\s*//' | xargs)

    match=$(grep -n "^$pk_val:" "$tname.data")
    [[ -z "$match" ]] && echo "SQL: No such row." && return

    row_number=$(echo "$match" | cut -d: -f1)
    old_row=$(sed -n "${row_number}p" "$tname.data")
    IFS=: read -r -a row_values <<< "$old_row"

    mapfile -t meta < "$tname.meta"

    idx=0
    for line in "${meta[@]}"; do
        name=$(echo "$line" | cut -d: -f1)
        [[ "$name" == "$col" ]] && row_values[$idx]="$val"
        ((idx++))
    done

    new_row=$(IFS=:; echo "${row_values[*]}")
    sed -i "${row_number}s/.*/$new_row/" "$tname.data"

    echo "SQL: Row updated."
}
