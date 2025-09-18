# PHP Functions Disabler for cPanel/WHM with LiteSpeed
A Bash script to automatically disable potentially dangerous PHP functions across multiple PHP versions on cPanel/WHM servers on CloudLinux.

## Features
### Automatic PHP Version Detection: 
Dynamically identifies installed PHP versions using rebuild_phpconf

### Multi-PHP Support: 
Works with both EasyApache (ea-php) and Alternative PHP (alt-php) versions

### Comprehensive Function Disabling: 
Disables 8 potentially dangerous PHP functions: pcntl_fork, pcntl_exec, shell_exec, exec system, passthru, proc_open, fsockopen

### Safety First: 
Creates backups of all modified php.ini files with timestamp

### Web Server Integration: 
Automatically restarts LiteSpeed or Apache after changes

### Verification Script: 
Generates a PHP script to verify which functions are disabled

### Supported PHP Versions
The script supports:

EasyApache PHP versions: 5.1 through 8.2
Alternative PHP versions: 4.4 through 8.4

### Prerequisites
cPanel/WHM server with LiteSpeed or Apache
Root or sudo privileges
Bash shell

## Usage
Run the script with root privileges:

```
sudo ./disable_php_functions.sh
```
### The script will:

- Detect all installed PHP versions
- Backup each php.ini file
- Add or modify the disable_functions directive
- Restart your web server
- Create a verification script at /var/www/html/disabled-php-functions.php

### Verification
After running the script, visit:
- http://your-server.com/disabled-php-functions.php
  
This will show you which of the targeted functions are disabled (green) or still enabled (red).

## Safety Features
- Creates backups of all modified php.ini files with timestamps
- Checks if files exist before modifying them
- Provides clear error messages if issues occur
- Fallback to hardcoded PHP version lists if automatic detection fails



### License

MIT License - feel free to modify and distribute.

### Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Disclaimer

This script modifies critical PHP configuration files. Always:
Test in a development environment first
Have recent backups of your server
Understand the implications of disabling PHP functions
### The authors are not responsible for any issues caused by running this script.
