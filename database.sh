create_database() {
    while true; do
        read -p "Enter database name: " db

        if [[ -z "$db" ]]; then
            echo "Database name cannot be empty."
        elif ! [[ "$db" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
            echo "Database name must start with a letter or underscore and can only contain letters, numbers, and underscores."
        elif [ -d "$DB_PATH/$db" ]; then
            echo "Database already exists!"
        else
            break
        fi
    done

    mkdir "$DB_PATH/$db"
    echo "Database '$db' created!"
}


list_databases() {
    echo "Available Databases:"
    for d in "$DB_PATH"*/; do
    basename "$d"
done

}

drop_database() {
    read -p "Enter database name: " db
    db_path="$DB_PATH/$db"
    if [ -d "$db_path" ]; then
        read -p "Are you sure you want to delete the database '$db'? (yes/no): " confirm
        if [[ "$confirm" == "yes" ]]; then
            rm -r "$db_path"
            echo "Database '$db' deleted."
        else
            echo "Deletion canceled."
        fi
    else
        echo "Database '$db' does not exist."
    fi
}

connect_database() {
    read -p "Enter database name: " db
    db_path="$DB_PATH/$db"
    if [ -d "$db_path" ]; then
        (
            cd "$db_path" || exit
            table_menu
        )
    else
        echo "Database '$db' not found!"
    fi
}