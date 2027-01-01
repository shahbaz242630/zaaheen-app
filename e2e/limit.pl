#!/usr/bin/perl
# Usage: limit.pl <seconds> <command...>
# Runs a command and everything it starts, and stops them all when time is up,
# ending with status 142. macOS has no `timeout` command.
use strict;
use warnings;

my $seconds = shift;
my $child = fork // die "fork: $!";
if ($child == 0) {
  setpgrp(0, 0);
  exec { $ARGV[0] } @ARGV or exit 127;
}
$SIG{ALRM} = sub {
  kill 'TERM', -$child;
  sleep 3;
  kill 'KILL', -$child;
  exit 142;
};
alarm $seconds;
waitpid $child, 0;
exit(($? & 127) ? 128 + ($? & 127) : $? >> 8);
