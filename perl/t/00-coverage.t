use strict;
use warnings;
use Test2::V0;
use lib 't/lib';
use PressureTest qw(require_repo header_functions read_lines repo_file);
use Math::RiceMath::Pressure;

require_repo();

my $header = header_functions();
my @names  = sort keys %{$header};
ok( scalar @names, 'the C header lists functions' ) or bail_out('no function found in the C header');
for my $name (@names) {
    ok( Math::RiceMath::Pressure->can($name), "wrapper for $name" );
    my $spec = $Math::RiceMath::Pressure::Functions::FUNCTIONS{$name};
    is( defined $spec->{uncertain} ? 1 : 0, $header->{$name}{propagate}, "$name: uncertain form matches the header" );
}
my @extra =
    grep { !exists $header->{$_} && !exists $Math::RiceMath::Pressure::Functions::BATCHES{$_} && $_ !~ /\Asettings_info(?:_count)?\z/ }
    Math::RiceMath::Pressure::function_names();
is( \@extra, [], 'each wrapper has a function in the header' );
my @propagate = grep { $header->{$_}{propagate} } @names;
ok( scalar @propagate, 'the C header has uncertain forms' );
my %batches;
for my $line ( read_lines( repo_file( 'capi', 'include', 'ricemath_pressure.h' ) ) ) {
    next if $line !~ /\Aint32_t rm_pressure_(\w+_batch)\((.*)\);/;
    my ( $name, $params ) = ( $1, $2 );
    $batches{$name} = [ $params =~ /const double \*(\w+)/g ];
    ok( Math::RiceMath::Pressure->can($name), "batch wrapper for $name" );
}
is( \%Math::RiceMath::Pressure::Functions::BATCHES, \%batches, 'batch argument names and order match the header' );
ok( Math::RiceMath::Pressure->can('settings_info'),       'settings info wrapper' );
ok( Math::RiceMath::Pressure->can('settings_info_count'), 'settings info count wrapper' );
done_testing;
