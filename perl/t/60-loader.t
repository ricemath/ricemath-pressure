use strict;
use warnings;
use Test2::V0;
use File::Temp qw(tempdir tempfile);
use File::Spec;
use File::Copy qw(copy);
use File::Path qw(make_path);
use Math::RiceMath::Pressure;

# Isolate discovery from installed libraries so every branch is deterministic.
my @calls;
my ( $fh, $library ) = tempfile();
close $fh or die "close: $!";
my $dir    = tempdir( CLEANUP => 1 );
my $name   = Math::RiceMath::Pressure::_library_name();
my $legacy = File::Spec->catfile( $dir, $name );
open my $out, '>', $legacy or die "write: $!";
close $out or die "close: $!";
my ( $alien, $system, $repo );
{
    local *Math::RiceMath::Pressure::_alien_library      = sub { push @calls, 'alien';  return $alien };
    local *Math::RiceMath::Pressure::_system_library     = sub { push @calls, 'system'; return $system };
    local *Math::RiceMath::Pressure::_repository_library = sub { push @calls, 'repo';   return $repo };
    local $ENV{RICEMATH_PRESSURE_LIB}                    = $library;
    local $ENV{RICEMATH_PRESSURE_LIB_DIR}                = $dir;
    is( Math::RiceMath::Pressure::_library_path(), $library, 'explicit library has first priority' );
    is( \@calls,                                   [],       'explicit library avoids discovery' );
    delete $ENV{RICEMATH_PRESSURE_LIB};
    is( Math::RiceMath::Pressure::_library_path(), $legacy, 'legacy folder remains supported' );
    delete $ENV{RICEMATH_PRESSURE_LIB_DIR};
    $alien = $library;
    is( Math::RiceMath::Pressure::_library_path(), $library,  'optional Alien precedes system discovery' );
    is( \@calls,                                   ['alien'], 'Alien stops further discovery' );
    @calls  = ();
    $alien  = undef;
    $system = $library;
    is( Math::RiceMath::Pressure::_library_path(), $library,           'system library is found' );
    is( \@calls,                                   [qw(alien system)], 'system precedes repository' );
    @calls  = ();
    $system = undef;
    $repo   = $library;
    is( Math::RiceMath::Pressure::_library_path(), $library,                'repository is the last fallback' );
    is( \@calls,                                   [qw(alien system repo)], 'all lookups are ordered' );
    $repo = undef;
    local $ENV{RICEMATH_PRESSURE_LIB} = File::Spec->catfile( $dir, 'missing' );
    my $ok = eval { Math::RiceMath::Pressure::_library_path(); 1 };
    ok( !$ok, 'no library fails' );
    my $error = $@;
    like( $error, qr/ricemath-pressure-capi.*Alien::RiceMath.*RICEMATH_PRESSURE_LIB/, 'one error names packages and variable' );
    is( scalar( () = $error =~ /C library of ricemath-pressure not found/g ), 1, 'one diagnostic' );
}
like( $name, qr/\A(?:libricemath_pressure_capi\.(?:so|dylib)|ricemath_pressure_capi\.dll)\z/, 'native platform filename' );

# A fresh interpreter loads a copied installation without a repository fallback.
my $installed = File::Spec->catdir( $dir, 'installed' );
my $package   = File::Spec->catdir( $installed, 'Math', 'RiceMath' );
make_path( File::Spec->catdir( $package, 'Pressure' ) );
for my $file ( 'Pressure.pm', map { "Pressure/$_.pm" } qw(Error Functions Settings) ) {
    copy( File::Spec->catfile( 'lib', 'Math', 'RiceMath', $file ), File::Spec->catfile( $package, $file ) )
        or die "copy module: $!";
}
{
    local $ENV{RICEMATH_PRESSURE_LIB};
    local $ENV{RICEMATH_PRESSURE_LIB_DIR};
    my $script = q{
        use FFI::CheckLib ();
        $INC{'Alien/RiceMath.pm'} = 1;
        local *FFI::CheckLib::find_lib = sub { return };
        eval { require Math::RiceMath::Pressure; 1 } or do { print $@; exit 1 };
    };
    open my $child, '-|', $^X, "-I$installed", '-e', $script
        or die "run missing-library import: $!";
    my $message = do { local $/; <$child> };
    my $success = close $child;
    ok( !$success, 'module import fails when no C library is installed' );
    like( $message, qr/ricemath-pressure-capi.*Alien::RiceMath.*RICEMATH_PRESSURE_LIB/, 'import diagnostic gives installation help' );
}
unlink $library or die "unlink temporary library: $!";
done_testing;
