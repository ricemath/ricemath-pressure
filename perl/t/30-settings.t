use strict;
use warnings;
use Test2::V0;
use File::Temp qw(tempdir);
use lib 't/lib';
use PressureTest             qw(repo_file read_lines);
use Math::RiceMath::Pressure qw(:all);

my $S = 'Math::RiceMath::Pressure::Settings';

# 1. Replay spec/config_cases.tsv (the parser is the one of the C library).
my @cases;
if ( -d repo_file('spec') ) {
    @cases = grep { length && !/\A#/ } read_lines( repo_file( 'spec', 'config_cases.tsv' ) );
}
else {
    note('repository config replay skipped: spec/ is absent from the standalone CPAN archive');
}
ok( scalar @cases, 'config cases found' ) or bail_out('no config case') if -d repo_file('spec');
for my $line (@cases) {
    my ( $id, $form, $raw, $expect, $checks ) = split /\t/, $line, -1;
    ( my $text = $raw ) =~ s/\\([nrt])/{ n => "\n", r => "\r", t => "\t" }->{$1}/ge;
    my $s       = $S->new;
    my $method  = $form eq 'yaml' ? 'apply_yaml' : 'apply_env_text';
    my @w       = split / /, $expect;
    my $applied = eval { $s->$method($text) };
    my $error   = $@;
    if ( $w[0] eq 'ok' ) {
        is( $applied, $w[1], "$id: applied" ) or diag("$error");
    }
    else {
        isa_ok( $error, ['Math::RiceMath::Pressure::Error'], "$id: error object" );
        is( [ $error ? ( $error->kind, $error->line ) : () ], [ $w[1], $w[2] ], "$id: kind and line" );
    }
    for my $check ( grep { length } split /;/, $checks // q{} ) {
        my ( $key, $rest ) = split /=/, $check, 2;
        my ( $v, $sd ) = split / /, $rest;
        my $got = $s->get($key);
        is( [ $got->{value}, $got->{std_dev} ], [ $v + 0, $sd + 0 ], "$id: $key" );
    }
}

# 2. The calls of the package.
my $s = $S->new;
is( $s->get('constants.speed_of_light'), { value => 299792458, std_dev => 0 }, 'default value' );
$s->set( 'constants.speed_of_light', [ 3e8, 5 ] );
is( $s->get('constants.speed_of_light'), { value => 3e8, std_dev => 5 }, 'set with a standard deviation' );
$s->set( 'constants.gravitational_constant', { num => 1, den => 4 } );
is( $s->get('constants.gravitational_constant')->{value}, 0.25, 'set a fraction' );
$s->set( 'constants', 'codata2022' );
is( $s->get('constants.speed_of_light')->{value}, 299792458, 'select a named set' );
my $err = eval { $s->set( 'constants.nope', 1 ); 1 } ? undef : $@;
is( $err->kind, 'UnknownKey', 'unknown key' );
$err = eval { $s->set( 'constants', 'nope' ); 1 } ? undef : $@;
is( $err->kind, 'UnknownSet', 'unknown set' );

# 3. YAML writing: the text of one object read into another gives the same settings.
$s->set( 'constants.speed_of_light', 3e8 );
my $other = $S->new;
$other->apply_yaml( $s->yaml );
is( $other->yaml,        $s->yaml,        'yaml round trip' );
is( $other->fingerprint, $s->fingerprint, 'same fingerprint' );
ok( $other->validate, 'validate' );
my $copy = $s->copy;
$copy->set( 'constants.speed_of_light', 2e8 );
is( $s->get('constants.speed_of_light')->{value}, 3e8, 'a copy is independent' );

# 4. From a file, and from the variables RICEMATH_PRESSURE_*.
my $dir  = tempdir( CLEANUP => 1 );
my $path = "$dir/settings.yml";
open my $fh, '>', $path or die "cannot write $path: $!";
print {$fh} "pressure:\n  constants.speed_of_light: 3e8\n" or die "write: $!";
close $fh                                                  or die "close: $!";
my $from_file = $S->from_file($path);
is( $from_file->get('constants.speed_of_light')->{value}, 3e8, 'settings from a file' );
like( $from_file->describe, qr/from: file \Q$path\E/, 'describe names the file' );
$err = eval { $S->from_file("$dir/missing.yml"); 1 } ? undef : $@;
is( $err->path, "$dir/missing.yml", 'a missing file gives an error with its path' );
my %env      = ( RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT => '3e8', PATH => '/bin' );
my $from_env = $S->from_env( \%env );
is( $from_env->get('constants.speed_of_light')->{value},                       3e8,           'settings from variables' );
is( $from_env->describe( as_hash => 1 )->{'constants.speed_of_light'}{source}, 'environment', 'describe: environment' );
$err = eval { $S->from_env( { RICEMATH_PRESSURE_NOPE => 1 } ); 1 } ? undef : $@;
is( $err->kind, 'UnknownKey', 'unknown variable' );

# 5. describe, and the default settings.
my $table = $S->new->describe( as_hash => 1 );
is( $table->{'constants.speed_of_light'}{unit}, 'm s^-1', 'describe: unit' );
like( $table->{'constants.speed_of_light'}{citation}, qr/CODATA 2022/, 'describe: citation' );
is( $table->{'constants.speed_of_light'}{source}, 'default', 'describe: source' );
set_default_settings($s);
is( default_settings(),                                                 $s,    'set the default' );
is( lame_radial_stress( 50e6, 0, 0.05, 0.1, 0.05, { settings => $s } ), -50e6, 'a call with settings' );

# Metadata is replayed from the settings specification, not the constants description.
if ( -d repo_file('spec') ) {
    my ( $heading, @rows ) = read_lines( repo_file( 'spec', 'settings.tsv' ) );
    my @columns = split /\t/, $heading;
    is( settings_info_count(), scalar @rows, 'metadata count from settings.tsv' );
    for my $index ( 0 .. $#rows ) {
        my @values = split /\t/, $rows[$index], -1;
        my %row;
        @row{@columns} = @values;
        for my $field ( sort keys %Math::RiceMath::Pressure::Functions::INFO_FIELDS ) {
            my $want = $row{$field};
            $want = q{} if $want eq '-';
            is( settings_info( $index, $field ), $want, "metadata $index $field from specification" );
            is( settings_info( $index, $Math::RiceMath::Pressure::Functions::INFO_FIELDS{$field} ),
                $want, "metadata $index numeric $field" );
        }
    }
}
for my $args ( [ -1, 'key' ], [ settings_info_count(), 'key' ], [ 0, 'unknown' ], [ 0, -1 ], [ 0, 1.5 ] ) {
    my $error = eval { settings_info( @{$args} ); 1 } ? undef : $@;
    is( $error->kind, 'OutOfRange', 'invalid metadata index or field' );
}
for my $args ( [], [0], [ 0, 'key', 'extra' ] ) {
    my $error = eval { settings_info( @{$args} ); 1 } ? undef : $@;
    is( $error->kind, 'BadArgument', 'metadata arity' );
}
my $count_error = eval { settings_info_count(0); 1 } ? undef : $@;
is( $count_error->kind, 'BadArgument', 'metadata count arity' );
done_testing;
