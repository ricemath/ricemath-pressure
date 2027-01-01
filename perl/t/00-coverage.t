use strict;
use warnings;
use Test2::V0;
use lib 't/lib';
use PressureTest qw(require_repo header_functions);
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
done_testing;
