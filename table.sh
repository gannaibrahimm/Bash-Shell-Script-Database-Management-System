#!/bin/bash
source sql_mode.sh
table_menu() {
    while true; do
        echo "======== TABLE MENU ========"
        echo "1) Create Table"
        echo "2) List Tables"
        echo "3) Drop Table"
        echo "4) Insert into Table"
        echo "5) Select From Table"
        echo "6) Delete From Table"
        echo "7) Update Table"
        echo "8) SQL Mode"
	echo "9) Back"
	echo "============================"

        read -p "Enter choice: " choice

        case $choice in
            1) create_table ;;
            2) list_tables ;;
            3) drop_table ;;
            4) insert_row ;;
            5) select_rows ;;
            6) delete_row ;;
            7) update_row ;;
            8) sql_mode ;;
            9) break ;;
            *) echo "Invalid option!" ;;
        esac
    done
}
list_tables() {
    echo "Tables:"
    ls *.meta 2>/dev/null | sed 's/.meta$//' || echo "No tables found."
}



create_table() {

    while true; do
        read -p "Enter table name: " tname

        if [[ -z "$tname" ]]; then
            echo "Table name cannot be empty."
        elif ! [[ "$tname" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
            echo "Table name can only contain letters, numbers, and underscores."
        elif [ -f "$tname.meta" ]; then
            echo "Table already exists."
        else
            break
        fi
    done


    while true; do
        read -p "Enter number of columns: " cols
        if [[ "$cols" =~ ^[1-9][0-9]*$ ]]; then
            break
        else
            echo "Invalid input. Enter a positive number."
        fi
    done


    touch "$tname.meta"
    touch "$tname.data"

    pk_set=0


    for (( i=1; i<=cols; i++ )); do

        while true; do
            read -p "Column $i name: " col
            if [[ -z "$col" ]]; then
                echo "Column name cannot be empty."
            elif [[ "$col" =~ [^a-zA-Z0-9_] ]]; then
                echo "Column name can only contain letters, numbers, and underscores."
            else
                break
            fi
        done


	while true; do
	    read -p "Datatype (INT/FLOAT/TEXT/BOOL): " dtype
	    dtype=${dtype^^}   

	    case "$dtype" in
		INT|FLOAT|TEXT|BOOL)
		    break
		    ;;
		*)
		    echo "Invalid datatype. Valid options: INT, FLOAT, TEXT, BOOL."
		    ;;
	    esac
	done



        if [ $pk_set -eq 0 ]; then
            while true; do
                read -p "Primary key? (yes/no): " pk
                if [[ "$pk" == "yes" ]]; then
                    pk_set=1
                    break
                elif [[ "$pk" == "no" ]]; then
                    break
                else
                    echo "Invalid input. Enter 'yes' or 'no'."
                fi
            done
        else
            pk="no"
        fi


        echo "$col:$dtype:$pk" >> "$tname.meta"
    done

    echo "Table '$tname' created successfully."
}

drop_table() {
    read -p "Enter table name: " tname
    if [ ! -f "$tname.meta" ]; then
        echo "Table '$tname' does not exist."
    else

        read -p "Are you sure you want to delete the table '$tname'? (yes/no): " confirm

        if [[ "$confirm" == "yes" ]]; then
            rm "$tname.meta" "$tname.data"
            echo "Table '$tname' deleted."
        else
            echo "Deletion canceled."
        fi
    fi
}

insert_row() {
    read -p "Enter table name: " tname

    if [ ! -f "$tname.meta" ]; then
        echo "Table not found."
        return
    fi

    declare -a row_values
    pk_index=-1
    pk_value=""

    IFS=$'\n' read -d '' -r -a columns < "$tname.meta"

    for i in "${!columns[@]}"; do
        IFS=':' read -r col_name col_type col_pk <<< "${columns[i]}"
        if [[ "$col_pk" == "yes" ]]; then
            pk_index=$i
            break
        fi
    done

    for i in "${!columns[@]}"; do
        IFS=':' read -r col_name col_type col_pk <<< "${columns[i]}"
        while true; do
            read -p "Enter value for $col_name ($col_type): " val

            if [[ "$col_type" == "int" && ! "$val" =~ ^-?[0-9]+$ ]]; then
                echo "Invalid integer value."
                continue
            elif [[ "$col_type" == "float" && ! "$val" =~ ^-?[0-9]+(\.[0-9]+)?$ ]]; then
                echo "Invalid float value."
                continue
            elif [[ "$col_type" == "bool" && ! "$val" =~ ^(true|false|0|1)$ ]]; then
                echo "Invalid boolean value (use true/false or 1/0)."
                continue
            elif [[ "$col_type" == "string" && -z "$val" ]]; then
                echo "String cannot be empty."
                continue
            fi

            if [[ $i -eq $pk_index ]]; then
                if [ -f "$tname.data" ]; then
                    if grep -q "^$val:" "$tname.data"; then
                        echo "Primary key must be unique."
                        continue
                    fi
                fi
            fi

            row_values+=("$val")
            break
        done
    done

    IFS=':'; echo "${row_values[*]}" >> "$tname.data"
    echo "Row inserted successfully."
}


select_rows() {
    read -p "Enter table name: " tname
    [ ! -f "$tname.meta" ] && { echo "Table not found."; return; }

    mapfile -t cols < "$tname.meta"
    pk_index=-1
    for i in "${!cols[@]}"; do
        IFS=':' read -r name _ pk <<< "${cols[i]}"
        [[ "$pk" == "yes" ]] && { pk_index=$i; pk_name=$name; }
        col_names[i]=$name
    done

    echo "1) All columns  2) Specific columns"
    read -p "Enter choice: " choice
    if [[ "$choice" == "1" ]]; then
        sel_indices=($(seq 0 $((${#col_names[@]}-1))))
    else
        echo "Columns:"
        for i in "${!col_names[@]}"; do echo "$((i+1))) ${col_names[i]}"; done
        while true; do
            read -p "Enter numbers (space-separated): " nums
            sel_indices=()
            valid=1
            for n in $nums; do
                (( n>=1 && n<=${#col_names[@]} )) || { valid=0; break; }
                sel_indices+=($((n-1)))
            done
            [[ $valid -eq 1 ]] && break
            echo "Invalid input! Try again."
        done
    fi

    read -p "Enter $pk_name value to filter (leave empty for all): " pk_val

    for i in "${sel_indices[@]}"; do echo -n "${col_names[i]} "; done; echo

    while IFS=: read -r -a row; do
        [[ -n "$pk_val" && "${row[$pk_index]}" != "$pk_val" ]] && continue
        for i in "${sel_indices[@]}"; do echo -n "${row[$i]} "; done; echo
    done < "$tname.data"
}

delete_row() {
    read -p "Enter table name: " tname
    [[ ! -f "$tname.meta" ]] && { echo "Table not found."; return; }

    pk_index=-1
    mapfile -t cols < "$tname.meta"
    for i in "${!cols[@]}"; do
        IFS=':' read -r name _ pk <<< "${cols[i]}"
        [[ "$pk" == "yes" ]] && { pk_index=$i; pk_name=$name; break; }
    done
    [[ $pk_index -eq -1 ]] && { echo "No primary key."; return; }

    read -p "Enter $pk_name to delete (leave empty to delete all): " pk_val
    if [[ -z "$pk_val" ]]; then
        > "$tname.data"
        echo "All rows deleted."
    else
        grep -v "^$pk_val:" "$tname.data" > "$tname.tmp" && mv "$tname.tmp" "$tname.data"
        echo "Row with $pk_name='$pk_val' deleted (if it existed)."
    fi
}

update_row() {
    read -p "Enter table name: " tname

    if [ ! -f "$tname.meta" ]; then
        echo "Table not found."
        return
    fi

    mapfile -t cols < "$tname.meta"
    pk_index=-1

    for i in "${!cols[@]}"; do
        IFS=':' read -r col_name col_type col_pk <<< "${cols[i]}"
        col_names[i]=$col_name
        col_types[i]=$col_type

        [[ "$col_pk" == "yes" ]] && { pk_index=$i; pk_name=$col_name; } 
    done

    read -p "Enter $pk_name value of the row you want to update: " pk_val
    if [[ -z "$pk_val" ]]; then
        echo "Primary key cannot be empty."
        return
    fi

    match=$(grep -n "^$pk_val:" "$tname.data")
    if [[ -z "$match" ]]; then
        echo "No row found with $pk_name = $pk_val"
        return
    fi

    row_number=$(echo "$match" | cut -d: -f1)
    old_row=$(sed -n "${row_number}p" "$tname.data")
    IFS=':' read -r -a row_values <<< "$old_row"

    echo "Current row values:"
    for i in "${!col_names[@]}"; do
        echo "$((i+1))) ${col_names[i]} = ${row_values[i]}"
    done

    read -p "Enter column number to update: " col_num
    col_index=$((col_num - 1))

    if (( col_index < 0 || col_index >= ${#col_names[@]} )); then
        echo "Invalid column number."
        return
    fi

    if [[ $col_index -eq $pk_index ]]; then
        echo "Primary key cannot be updated."
        return
    fi

    col_name=${col_names[$col_index]}
    col_type=${col_types[$col_index]}

    while true; do
        read -p "Enter new value for $col_name ($col_type): " new_val

        if [[ "$col_type" == "INT" && ! "$new_val" =~ ^-?[0-9]+$ ]]; then
            echo "Invalid INT value."
            continue
        elif [[ "$col_type" == "FLOAT" && ! "$new_val" =~ ^-?[0-9]+(\.[0-9]+)?$ ]]; then
            echo "Invalid FLOAT value."
            continue
        elif [[ "$col_type" == "BOOL" && ! "$new_val" =~ ^(true|false|1|0)$ ]]; then
            echo "Invalid BOOL value."
            continue
        elif [[ "$col_type" == "TEXT" && -z "$new_val" ]]; then
            echo "TEXT cannot be empty."
            continue
        fi

        break
    done

    row_values[$col_index]="$new_val"

    new_row=$(IFS=:; echo "${row_values[*]}")
    sed -i "${row_number}s/.*/$new_row/" "$tname.data"

    echo "Row updated successfully."
}
