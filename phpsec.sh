#!/bin/bash

# Script to disable PHP functions in global php.ini files on a cPanel/WHM 

# List of PHP versions to modify

# Dynamically fetch installed PHP versions
phpconf_output=$(/usr/local/cpanel/bin/rebuild_phpconf --current 2>/dev/null)

if [ -z "$phpconf_output" ]; then
    echo "Warning: Failed to fetch PHP versions from rebuild_phpconf. Using hardcoded lists."
    # Fall back to hardcoded versions (keep your original arrays here)
    EA_PHP_VERSIONS=(
        "ea-php51" "ea-php52" "ea-php53" "ea-php54" "ea-php55" "ea-php56"
        "ea-php70" "ea-php71" "ea-php72" "ea-php73" "ea-php74" "ea-php80"
        "ea-php81" "ea-php82"
    )
    ALT_PHP_VERSIONS=(
        "alt-php44" "alt-php51" "alt-php52" "alt-php53" "alt-php54" "alt-php55"
        "alt-php56" "alt-php70" "alt-php71" "alt-php72" "alt-php73" "alt-php74"
        "alt-php80" "alt-php81" "alt-php82" "alt-php83" "alt-php84" 
    )
else
    # Extract ea-php versions (lines starting with ea-php)
    EA_PHP_VERSIONS=($(echo "$phpconf_output" | grep '^ea-php' | awk '{print $1}'))
    # Extract alt-php versions (lines starting with alt-php)
    ALT_PHP_VERSIONS=($(echo "$phpconf_output" | grep '^alt-php' | awk '{print $1}'))
    echo "Dynamically loaded ${#EA_PHP_VERSIONS[@]} ea-php versions and ${#ALT_PHP_VERSIONS[@]} alt-php versions."
fi

# Functions to disable
DISABLE_FUNCTIONS="pcntl_fork,pcntl_exec,shell_exec,exec,system,passthru,proc_open,fsockopen"

# Function to get PHP version number (e.g., "ea-php71" -> "7.1")
get_php_version_number() {
    local version=$1
    if [[ $version =~ ea-php([0-9])([0-9]) ]]; then
        echo "${BASH_REMATCH[1]}.${BASH_REMATCH[2]}"
    elif [[ $version =~ alt-php([0-9])([0-9]) ]]; then
        echo "${BASH_REMATCH[1]}.${BASH_REMATCH[2]}"
    else
        echo ""
    fi
}

# Function to check if a file exists
check_file_exists() {
    local file=$1
    if [ -f "$file" ]; then
        return 0
    else
        return 1
    fi
}

# Function to modify php.ini
modify_php_ini() {
    local php_ini=$1
    local backup_file="${php_ini}.bak_$(date +%F_%H-%M-%S)"

    echo "Processing $php_ini..."

    # Backup php.ini
    if check_file_exists "$php_ini"; then
        cp "$php_ini" "$backup_file"
        echo "Backed up $php_ini to $backup_file"
    else
        echo "Error: $php_ini not found, skipping."
        return 1
    fi

    # Check if disable_functions exists
    if grep -q "^disable_functions" "$php_ini"; then
        # Update existing disable_functions
        sed -i "s/^disable_functions.*/disable_functions = $DISABLE_FUNCTIONS/" "$php_ini"
        echo "Updated disable_functions in $php_ini"
    else
        # Add disable_functions
        echo "disable_functions = $DISABLE_FUNCTIONS" >> "$php_ini"
        echo "Added disable_functions to $php_ini"
    fi
}

# Main script
echo "Starting script to disable PHP functions: $DISABLE_FUNCTIONS"

# Function to process ea-php versions
process_ea_php() {
    local version=$1
    local php_ini="/opt/cpanel/$version/root/etc/php.ini"

    # Check if php.ini exists
    if ! check_file_exists "$php_ini"; then
        echo "Error: php.ini not found for $version at $php_ini"
        return 1
    fi

    # Modify php.ini
    modify_php_ini "$php_ini"
}

# Function to process alt-php versions
process_alt_php() {
    local version=$1
    local php_version=${version#alt-php} # Extract version number (e.g., "84" from "alt-php84")
    local php_ini="/opt/alt/php$php_version/etc/php.ini"

    # Check if php.ini exists
    if ! check_file_exists "$php_ini"; then
        echo "Error: php.ini not found for $version at $php_ini"
        return 1
    fi

    # Modify php.ini
    modify_php_ini "$php_ini"
}

# Process ea-php versions
echo "Processing ea-php versions..."
for version in "${EA_PHP_VERSIONS[@]}"; do
    process_ea_php "$version"
done

# Process alt-php versions
echo "Processing alt-php versions..."
for version in "${ALT_PHP_VERSIONS[@]}"; do
    process_alt_php "$version"
done

# Restart Apache or LiteSpeed web server
echo "Restarting web server..."
if [ -x "/scripts/restartsrv_lsws" ]; then
    /scripts/restartsrv_lsws
    if [ $? -eq 0 ]; then
        echo "LiteSpeed restarted successfully"
    else
        echo "Warning: Failed to restart LiteSpeed, continuing with remaining steps."
    fi
elif [ -x "/scripts/restartsrv_httpd" ]; then
    /scripts/restartsrv_httpd
    if [ $? -eq 0 ]; then
        echo "Apache restarted successfully"
    else
        echo "Warning: Failed to restart Apache, continuing with remaining steps."
    fi
else
    echo "Warning: Web server restart command not found. Please restart manually (e.g., 'systemctl restart lsws' or 'systemctl restart httpd')."
fi
# Force update CageFS
#cagefsctl --force-update && cagefsctl -M

# Create a verification PHP script
VERIFY_SCRIPT="/var/www/html/disabled-php-functions.php"
echo "Creating verification script at $VERIFY_SCRIPT"
cat > "$VERIFY_SCRIPT" << 'EOF'
<?php
$functions = [
    'pcntl_fork',
    'pcntl_exec',
    'shell_exec',
    'exec',
    'system',
    'passthru',
    'proc_open',
    'fsockopen',
];

foreach ($functions as $function) {
    if (function_exists($function)) {
        echo "$function is <span style=\"color: red;\">enabled</span><br>";
    } else {
        echo "$function is <span style=\"color: green;\">disabled</span><br>";
    }
}
?>
EOF
