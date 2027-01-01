use strict;
use warnings;
use Test2::V0;
use lib 't/lib';
use PressureTest qw(require_repo reference_rows enum_option);
use Math::RiceMath::Pressure;

require_repo();

my @rows = reference_rows();
ok( scalar @rows, 'reference rows found' ) or bail_out('no reference row');

sub close_to {
    my ( $got, $want, $rel, $scale ) = @_;
    return abs( $got - $want ) <= $rel * abs($want) + 1e-12 * $scale;
}

for my $row (@rows) {
    my $name = $row->{function};
    my $spec = $Math::RiceMath::Pressure::Functions::FUNCTIONS{$name};
    my @word = $row->{option} eq '-' ? () : split /:/, $row->{option};
    my ( @args, @numbers );
    for my $def ( @{ $spec->{args} } ) {
        if ( $def->[1] eq 'd' ) { my $v = shift @{ $row->{inputs} }; push @args, $v + 0; push @numbers, $v + 0 }
        else                    { push @args, enum_option( $def->[2], shift @word ) }
    }
    my ($scale) = sort { $b <=> $a } map { abs } @numbers;
    my $label   = "$name $row->{case} $row->{output}";
    my $batch   = $name . '_batch';
    if ( exists $Math::RiceMath::Pressure::Functions::BATCHES{$batch} ) {
        my @arrays    = map { [ $_, $_, $_ ] } @args;
        my $got_batch = Math::RiceMath::Pressure->can($batch)->(@arrays);
        is( scalar @{$got_batch}, 3, "$label batch length" );
        for my $v ( @{$got_batch} ) {
            ok( close_to( $v, $row->{value}, 1e-12, $scale ), "$label batch oracle replay" );
            is( pack( 'd', $v ), pack( 'd', Math::RiceMath::Pressure->can($name)->(@args) ), "$label batch scalar bits" );
        }
    }
    my $got   = Math::RiceMath::Pressure->can($name)->(@args);
    my $value = ref $got ? $got->{ $row->{output} } : $got;
    ok( defined $value && close_to( $value, $row->{value}, 1e-12, $scale ), "$label value" ) or diag("got $value, want $row->{value}");
    next if !defined $spec->{uncertain} || @{ $row->{gradient} } != @numbers;
    my @sd  = map { abs($_) * 1e-3 } @numbers;
    my $u   = Math::RiceMath::Pressure->can($name)->( @args, { std_dev => \@sd } );
    my $uv  = ref $got ? $u->{ $row->{output} } : $u;
    my $sum = 0;
    $sum += ( $row->{gradient}[$_] * $sd[$_] )**2 for 0 .. $#sd;
    ok( close_to( $uv->{value},   $row->{value}, 1e-12, $scale ), "$label uncertain value" );
    ok( close_to( $uv->{std_dev}, sqrt $sum,     1e-8,  0 ),      "$label standard deviation from the gradient" )
        or diag( "got $uv->{std_dev}, want " . sqrt $sum );
}
my %seen;
for my $row ( reference_rows() ) {
    my $batch = $row->{function} . '_batch';
    next if !exists $Math::RiceMath::Pressure::Functions::BATCHES{$batch} || $seen{$batch}++;
    my $call   = Math::RiceMath::Pressure->can($batch);
    my @arrays = map { [ $_ + 0, $_ + 0, $_ + 0 ] } @{ $row->{inputs} };
    my @before = map { [ @{$_} ] } @arrays;
    $call->(@arrays);
    is( \@arrays,                      \@before, "$batch leaves input arrays unchanged" );
    is( $call->( map { [] } @arrays ), [],       "$batch empty arrays" );
    my @vary = map { [] } @arrays;
    my @want;

    for my $other ( reference_rows() ) {
        next if $other->{function} ne $row->{function};
        push @want,          Math::RiceMath::Pressure->can( $row->{function} )->( @{ $other->{inputs} } );
        push @{ $vary[$_] }, $other->{inputs}[$_] for 0 .. $#vary;
    }
    is( [ map { pack 'd', $_ } @{ $call->(@vary) } ], [ map { pack 'd', $_ } @want ], "$batch varied rows keep order and bits" );
    my $err = eval { $call->(); 1 } ? undef : $@;
    is( $err->kind, 'BadArgument', "$batch missing arrays" );
    $err = eval { $call->( @arrays, [] ); 1 } ? undef : $@;
    is( $err->kind, 'BadArgument', "$batch extra arrays" );
    $err = eval { $call->( undef, @arrays[ 1 .. $#arrays ] ); 1 } ? undef : $@;
    is( $err->kind, 'BadArgument', "$batch non-array input" );
    $err = eval { $call->( [], @arrays[ 1 .. $#arrays ] ); 1 } ? undef : $@;
    is( $err->kind, 'LengthMismatch', "$batch unequal lengths" );
    $arrays[0][1] = 'nan';
    $err = eval { $call->(@arrays); 1 } ? undef : $@;
    isa_ok( $err, ['Math::RiceMath::Pressure::Error'], "$batch rejected row error" );
    is( $err->kind,      'OutOfRange',                                             "$batch rejected row kind" );
    is( $err->bad_index, 1,                                                        "$batch first failing index" );
    is( $err->argument,  $Math::RiceMath::Pressure::Functions::BATCHES{$batch}[0], "$batch rejected argument" );
}
is( [ sort keys %seen ], [ sort keys %Math::RiceMath::Pressure::Functions::BATCHES ], 'every batch has oracle replay and edge tests' );
done_testing;
