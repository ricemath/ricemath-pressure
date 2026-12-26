use strict;
use warnings;
use Test2::V0;
use File::Temp qw(tempdir);
use lib 't/lib';
use PressureTest qw(repo_file read_lines);

# The example of perl/README.md runs and prints the output that the page shows.
my $text     = join "\n", read_lines( repo_file( 'perl', 'README.md' ) );
my ($code)   = $text =~ /## Example\n\n```perl\n(.*?)```/s;
my ($output) = $text =~ /\nOutput:\n\n```text\n(.*?)```/s;
ok( $code && $output, 'the page has an example and its output' ) or bail_out('no example in the page');
like( $text, qr/\A<!-- user-page -->/, 'the page has the user-page mark' );
my $dir  = tempdir( CLEANUP => 1 );
my $file = "$dir/example.pl";
open my $fh, '>', $file or die "cannot write $file: $!";
print {$fh} $code or die "write: $!";
close $fh         or die "close: $!";
my $got = qx{$^X -Ilib $file 2>&1};
is( $got, $output, 'the output of the example' );
done_testing;
