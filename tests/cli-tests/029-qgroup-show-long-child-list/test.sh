#!/bin/bash
# A qgroup with a long list of member qgroups (e.g. all snapshots in 1/0) must
# not pad all the other lines of 'qgroup show -c' to the length of the list

source "$TEST_TOP/common" || exit

check_prereq mkfs.btrfs
check_prereq btrfs

setup_root_helper
prepare_test_dev

run_check_mkfs_test_dev
run_check_mount_test_dev
run_check $SUDO_HELPER "$TOP/btrfs" quota enable "$TEST_MNT"
run_check $SUDO_HELPER "$TOP/btrfs" qgroup create 1/0 "$TEST_MNT"
for i in {1..16}; do
	run_check $SUDO_HELPER "$TOP/btrfs" subvolume create "$TEST_MNT/subv$i"
	rootid=$(run_check_stdout "$TOP/btrfs" inspect-internal rootid "$TEST_MNT/subv$i")
	run_check $SUDO_HELPER "$TOP/btrfs" qgroup assign --no-rescan "0/$rootid" 1/0 "$TEST_MNT"
done
run_check $SUDO_HELPER "$TOP/btrfs" quota rescan -w "$TEST_MNT"

out=$(run_check_stdout $SUDO_HELPER "$TOP/btrfs" qgroup show -pc "$TEST_MNT")
if ! echo "$out" | grep "^1/0 " | grep -q "0/$rootid"; then
	_fail "child list of 1/0 not printed in full"
fi
# The 16 children make a list of about 100 characters, no other column needs
# that much padding
if echo "$out" | grep -v "^1/0 " | grep -q " \{40\}"; then
	_fail "lines padded to the length of the child list of 1/0"
fi

run_check $SUDO_HELPER "$TOP/btrfs" quota disable "$TEST_MNT"
run_check_umount_test_dev
