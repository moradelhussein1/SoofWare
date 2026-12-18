# Collector Bug Stories

Owner: Morad

## BUG-01: Missing CPU Temperature Sensors

Actual issue:
Ubuntu VirtualBox could not provide physical CPU temperature.

Root cause:
Physical hardware temperature sensors were not exposed
to the virtual machine in the tested environment.

Initial assumption:
Installing Linux sensor tools might make sensor readings available.

Solution:
Read the physical CPU temperature on Windows using
LibreHardwareMonitor and transfer it through VirtualBox
Guest Properties.

Verification:
Ubuntu received real values, including 63.0 C and 69.0 C.
The Docker collector later received 69.0 C through the host relay.

## BUG-02: LibreHardwareMonitor WMI Failure

Actual error:
Get-CimInstance: Invalid namespace
HRESULT 0x8004100e

Initial assumption:
The WMI namespace should be available after application startup.

Root cause:
The newer LibreHardwareMonitor release removed WMI support.

Solution:
Use its localhost JSON endpoint instead.

Verification:
The endpoint returned CPU Package power and temperature.
The bridge filtered temperature readings by their Celsius unit.

## BUG-03: VBoxControl Permission Failure

Actual error:
Could not contact the host system.
Make sure that you have sufficient user permissions.

Root cause:
The ordinary Ubuntu user could not perform the required
VirtualBox guest property operation.

Solution:
Grant passwordless sudo only for the exact guest property
read command, instead of running the complete collector as root.

Verification:
The collector received a real host temperature through
the restricted command.

## BUG-04: VBoxControl Executable Path

Actual error:
sudo: '/usr/bin/VBoxControl': command not found

Root cause:
VBoxControl was installed under /usr/sbin/VBoxControl.

Solution:
Locate the executable using command -v and update
the restricted sudoers entry.

Verification:
get_host_temperature returned 69.0.
read_cpu_temperature returned 69.0 host.

The final implementation detects the executable path dynamically.

