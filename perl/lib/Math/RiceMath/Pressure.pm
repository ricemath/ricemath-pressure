package Math::RiceMath::Pressure;
use strict;
use warnings;

use Carp ();
use Exporter 'import';
use File::Basename qw(dirname);
use File::Spec;
use FFI::Platypus 2.00;
use FFI::CheckLib         ();
use FFI::Platypus::Buffer qw(scalar_to_buffer);
use Scalar::Util          qw(blessed looks_like_number);

use Math::RiceMath::Pressure::Error;
use Math::RiceMath::Pressure::Functions;
use Math::RiceMath::Pressure::Settings;

our $VERSION = '0.1.0';

my @NAMES = @Math::RiceMath::Pressure::Functions::NAMES;
our @EXPORT_OK   = ( @NAMES, qw(default_settings set_default_settings) );
our %EXPORT_TAGS = ( all => [@EXPORT_OK] );

my $FFI;
my %FN;
my $DEFAULT;

sub _library_name {
    return
          $^O eq 'MSWin32' ? 'ricemath_pressure_capi.dll'
        : $^O eq 'darwin'  ? 'libricemath_pressure_capi.dylib'
        :                    'libricemath_pressure_capi.so';
}

sub _alien_library {
    return if !eval { require Alien::RiceMath; 1 };
    my @paths = eval { Alien::RiceMath->dynamic_libs };
    for my $path (@paths) {
        return $path if defined $path && -f $path && File::Basename::basename($path) eq _library_name();
    }
    return;
}

sub _system_library {
    return FFI::CheckLib::find_lib( lib => 'ricemath_pressure_capi' );
}

sub _repository_library {
    my $folder = File::Spec->rel2abs( dirname(__FILE__) );
    while (1) {
        if ( -f File::Spec->catfile( $folder, 'Cargo.toml' ) && -d File::Spec->catdir( $folder, 'capi' ) ) {
            for my $profile (qw(release debug)) {
                my $path = File::Spec->catfile( $folder, 'target', $profile, _library_name() );
                return $path if -f $path;
            }
            return;
        }
        my $parent = dirname($folder);
        return if $parent eq $folder;
        $folder = $parent;
    }
    return;
}

sub _library_path {
    if ( defined $ENV{RICEMATH_PRESSURE_LIB} && -f $ENV{RICEMATH_PRESSURE_LIB} ) {
        return $ENV{RICEMATH_PRESSURE_LIB};
    }
    if ( defined $ENV{RICEMATH_PRESSURE_LIB_DIR} ) {
        my $path = File::Spec->catfile( $ENV{RICEMATH_PRESSURE_LIB_DIR}, _library_name() );
        return $path if -f $path;
    }
    for my $lookup ( \&_alien_library, \&_system_library, \&_repository_library ) {
        my $path = $lookup->();
        return $path if defined $path && length $path;
    }
    Carp::croak( 'C library of ricemath-pressure not found; install ricemath-pressure-capi or optional Alien::RiceMath; '
            . 'set RICEMATH_PRESSURE_LIB to the library file (or RICEMATH_PRESSURE_LIB_DIR to its folder)' );
}

sub _ffi {
    return $FFI //= do {
        my $ffi = FFI::Platypus->new( api => 2 );
        $ffi->lib( _library_path() );
        $ffi;
    };
}

# Calls C function $name with the argument types in $types (the detail pointer is added).
# Returns the status and the detail as a hash.
sub _status {
    my ( $name, $types, @arg ) = @_;
    my $fn     = $FN{"$name/@$types"} //= _ffi()->function( "rm_pressure_$name" => [ @{$types}, 'opaque' ] => 'sint32' );
    my $detail = "\0" x 128;
    my ($dptr) = scalar_to_buffer($detail);
    my $code   = $fn->( @arg, $dptr );
    my ( undef, $argument, $reason, $line ) = unpack 'l Z48 Z64 L', $detail;
    return ( $code, { argument => $argument, reason => $reason, line => $line } );
}

sub _fail {
    my ( $code, $detail, %extra ) = @_;
    return Math::RiceMath::Pressure::Error->from_status( $code, %{$detail}, %extra );
}

sub _number {
    my ( $value, $argument ) = @_;
    if ( !defined $value || ref $value || !looks_like_number($value) ) {
        Math::RiceMath::Pressure::Error->throw(
            kind     => 'NotFinite',
            argument => $argument,
            reason   => 'not a number'
        );
    }
    return $value + 0;
}

sub _enum {
    my ( $value, $class, $argument ) = @_;
    my $members = $Math::RiceMath::Pressure::Functions::ENUMS{$class};
    if ( defined $value && !ref $value ) {
        return $value + 0 if $value =~ /\A[0-9]+\z/ && grep { $_ == $value } values %{$members};
        my $key = uc $value;
        return $members->{$key} if exists $members->{$key};
    }
    Math::RiceMath::Pressure::Error->throw(
        kind     => 'OutOfRange',
        argument => $argument,
        reason   => "not a member of $class"
    );
    return;
}

my %WARNING = ( 1 => 'near_limit', 2 => 'outside_calibration' );

sub _uncertain {
    my ( $value, $std_dev, $kind, $input ) = @_;
    my $warning = $kind ? { kind => ( $WARNING{$kind} // "kind_$kind" ), input => $input } : undef;
    return { value => $value, std_dev => $std_dev, warning => $warning };
}

sub _decode_fields {
    my ( $buffer, $struct ) = @_;
    my %out;
    for my $field ( @{ $struct->{fields} } ) {
        my ( $name, $kind, $offset ) = @{$field};
        $out{$name} = unpack( ( $kind eq 'd' ? '@' . $offset . ' d' : '@' . $offset . ' l' ), $buffer );
    }
    return \%out;
}

sub _check_settings {
    my ($settings) = @_;
    return if !defined $settings;
    return if blessed($settings) && $settings->isa('Math::RiceMath::Pressure::Settings');
    Math::RiceMath::Pressure::Error->throw(
        kind     => 'BadSetting',
        argument => 'settings',
        reason   => 'not a Settings object'
    );
    return;
}

sub call_function {
    my ( $name, @arg ) = @_;
    my $spec = $Math::RiceMath::Pressure::Functions::FUNCTIONS{$name} or Carp::croak("no function $name");
    my $opt  = @arg && ref $arg[-1] eq 'HASH' ? pop @arg : {};
    for my $key ( keys %{$opt} ) {
        next if $key =~ /\A(?:std_dev|correlation|settings)\z/;
        Math::RiceMath::Pressure::Error->throw( kind => 'BadArgument', argument => $key, reason => 'unknown option' );
    }
    my @def = @{ $spec->{args} };
    if ( @arg != @def ) {
        Math::RiceMath::Pressure::Error->throw(
            kind     => 'BadArgument',
            argument => $name,
            reason   => sprintf( 'need %d arguments, got %d', scalar @def, scalar @arg )
        );
    }
    _check_settings( $opt->{settings} );
    my ( @numbers, @enums, @all );
    for my $i ( 0 .. $#def ) {
        my ( $arg_name, $kind, $class ) = @{ $def[$i] };
        if ( $kind eq 'd' ) {
            my $v = _number( $arg[$i], $arg_name );
            push @numbers, $v;
            push @all,     $v;
        }
        else {
            my $v = _enum( $arg[$i], $class, $arg_name );
            push @enums, $v;
            push @all,   $v;
        }
    }
    my $struct = $spec->{out} eq 'double' ? undef : $Math::RiceMath::Pressure::Functions::STRUCTS{ $spec->{out} };
    return defined $opt->{std_dev}
        ? _call_uncertain( $name, $spec, $struct, \@numbers, \@enums, $opt )
        : _call_plain( $name, $spec, $struct, \@def, \@all, $opt );
}

sub _call_plain {
    my ( $name, $spec, $struct, $def, $all, $opt ) = @_;
    if ( defined $opt->{correlation} ) {
        Math::RiceMath::Pressure::Error->throw(
            kind     => 'BadCorrelation',
            argument => 'correlation',
            reason   => 'no std_dev given'
        );
    }
    my $out    = "\0" x ( $struct ? $struct->{size} : 8 );
    my ($optr) = scalar_to_buffer($out);
    my @types  = ( ( map { $_->[1] eq 'd' ? 'double' : 'sint32' } @{$def} ), 'opaque' );
    my ( $code, $detail ) = _status( $name, \@types, @{$all}, $optr );
    die _fail( $code, $detail ) if $code != 0;
    return $struct ? _decode_fields( $out, $struct ) : unpack( 'd', $out );
}

sub _call_uncertain {
    my ( $name, $spec, $struct, $numbers, $enums, $opt ) = @_;
    my $rows = $spec->{uncertain};
    if ( !defined $rows ) {
        Math::RiceMath::Pressure::Error->throw( kind => 'Unavailable', argument => $name, reason => 'no uncertain form' );
    }
    my $n  = @{$numbers};
    my $sd = $opt->{std_dev};
    if ( ref $sd ne 'ARRAY' || @{$sd} != $n ) {
        Math::RiceMath::Pressure::Error->throw(
            kind     => 'BadStdDev',
            argument => 'std_dev',
            reason   => "need an array of $n numbers"
        );
    }
    my @sd = map { _number( $_, 'std_dev' ) } @{$sd};
    my $correlation;
    if ( defined $opt->{correlation} ) {
        my @flat = map { ref $_ eq 'ARRAY' ? @{$_} : $_ } @{ $opt->{correlation} };
        if ( @flat != $n * $n ) {
            Math::RiceMath::Pressure::Error->throw(
                kind     => 'BadCorrelation',
                argument => 'correlation',
                reason   => "need $n x $n values"
            );
        }
        $correlation = pack 'd*', map { _number( $_, 'correlation' ) } @flat;
    }
    my $values = pack 'd*', @{$numbers};
    my $sds    = pack 'd*', @sd;
    my $count  = $struct ? @{$rows}    : 1;
    my $size   = $struct ? 80 * $count : 72;
    my $out    = "\0" x $size;
    my $grad   = "\0" x ( 8 * $n * $count );
    my ($vp)   = scalar_to_buffer($values);
    my ($sp)   = scalar_to_buffer($sds);
    my ($cp)   = defined $correlation ? scalar_to_buffer($correlation) : (undef);
    my ($op)   = scalar_to_buffer($out);
    my ($gp)   = scalar_to_buffer($grad);
    my @types  = ( 'opaque', 'opaque', 'opaque', ( map { 'sint32' } @{$enums} ), 'opaque', 'opaque' );
    my ( $code, $detail ) = _status( "$name\_propagate", \@types, $vp, $sp, $cp, @{$enums}, $op, $gp );
    die _fail( $code, $detail )                      if $code != 0;
    return _uncertain( unpack( 'd d l Z48', $out ) ) if !$struct;
    my %result;

    for my $i ( 0 .. $count - 1 ) {
        my ( $status, @f ) = unpack( '@' . ( 80 * $i ) . ' l x4 d d l Z48', $out );
        die _fail( $status, { argument => $name, reason => 'an output failed', line => 0 } ) if $status != 0;
        $result{ $rows->[$i] } = _uncertain(@f);
    }
    return \%result;
}

# Aliases in this package: Math::RiceMath::Pressure::lame_radial_stress(...)
for my $name (@NAMES) {
    no strict 'refs';    ## no critic (ProhibitNoStrict)
    *{$name} = \&{"Math::RiceMath::Pressure::Functions::$name"};
}

sub default_settings {
    return $DEFAULT //= Math::RiceMath::Pressure::Settings->new;
}

sub set_default_settings {
    my ($settings) = @_;
    _check_settings($settings);
    $DEFAULT = $settings;
    return $DEFAULT;
}

sub function_names { return @NAMES }

# Resolve the C library at load time so a missing installation gives one diagnostic.
_ffi();

1;
