package Math::RiceMath::Pressure::Settings;
use strict;
use warnings;

use Carp ();
use FFI::Platypus::Buffer qw(scalar_to_buffer);
use Scalar::Util qw(looks_like_number);

use Math::RiceMath::Pressure::Error;

our $VERSION = '0.1.0';

my $PREFIX = 'RICEMATH_PRESSURE_';

sub _call {
    my ( $name, $types, @arg ) = @_;
    return Math::RiceMath::Pressure::_status( $name, $types, @arg );
}

sub _size_align {
    my $buffer = "\0" x 16;
    my ($ptr) = scalar_to_buffer($buffer);
    my $fn_size  = Math::RiceMath::Pressure::_ffi()->function( 'rm_pressure_settings_size'  => ['opaque'] => 'sint32' );
    my $fn_align = Math::RiceMath::Pressure::_ffi()->function( 'rm_pressure_settings_align' => ['opaque'] => 'sint32' );
    $fn_size->($ptr);
    my $size = unpack 'Q', $buffer;
    $fn_align->($ptr);
    return ( $size, unpack 'Q', $buffer );
}

sub _bytes {
    my ($text) = @_;
    utf8::encode( my $copy = $text );
    return $copy;
}

sub new {
    my ($class) = @_;
    my ( $size, $align ) = _size_align();
    my $raw = "\0" x ( $size + $align );
    my ($ptr) = scalar_to_buffer($raw);
    my $self = bless { size => $size, raw => $raw, block => $ptr + ( -$ptr % $align ), origin => {} }, $class;
    $self->_check( _call( 'settings_default', [ 'opaque', 'size_t' ], $self->{block}, $size ) );
    $self->{keys} = [ $self->keys_list ];
    $self->{origin}{$_} = 'default' for @{ $self->{keys} };
    return $self;
}

sub _check {
    my ( $self, $code, $detail, %extra ) = @_;
    die Math::RiceMath::Pressure::_fail( $code, $detail, %extra ) if $code != 0;
    return 1;
}

sub _text_field {
    my ( $self, $name, $types, @arg ) = @_;
    my $cap = 8192;
    while (1) {
        my $buf    = "\0" x $cap;
        my $needed = "\0" x 8;
        my ($bp) = scalar_to_buffer($buf);
        my ($np) = scalar_to_buffer($needed);
        my ( $code, $detail ) = _call( $name, $types, @arg, $bp, $cap, $np );
        if ( $code == 0 ) {
            my $text = unpack 'Z*', $buf;
            utf8::decode($text);
            return $text;
        }
        $self->_check( $code, $detail ) if $code != 102;
        $cap = ( unpack 'Q', $needed ) + 1;
    }
}

sub _info_count {
    my $buffer = "\0" x 8;
    my ($ptr) = scalar_to_buffer($buffer);
    Math::RiceMath::Pressure::_ffi()->function( 'rm_pressure_settings_info_count' => ['opaque'] => 'sint32' )->($ptr);
    return unpack 'Q', $buffer;
}

sub _info {
    my ( $self, $index, $field ) = @_;
    return $self->_text_field( 'settings_info', [ 'size_t', 'sint32', 'opaque', 'size_t', 'opaque' ], $index, $field );
}

sub keys_list {
    my ($self) = @_;
    return map { $self->_info( $_, 0 ) } 0 .. _info_count() - 1;
}

sub _apply_text {
    my ( $self, $fn, $text, $path ) = @_;
    my $bytes = _bytes($text);
    my $padded = $bytes . "\0";
    my ($tp) = scalar_to_buffer($padded);
    my $applied = "\0" x 8;
    my ($ap) = scalar_to_buffer($applied);
    my ( $code, $detail ) = _call( $fn, [ 'opaque', 'opaque', 'size_t', 'opaque' ], $self->{block}, $tp, length $bytes, $ap );
    $self->_check( $code, $detail, path => $path );
    return unpack 'Q', $applied;
}

sub _snapshot {
    my ($self) = @_;
    return { map { my $m = $self->get($_); ( $_ => "$m->{value} $m->{std_dev}" ) } @{ $self->{keys} } };
}

sub _tracked {
    my ( $self, $where, $code ) = @_;
    my $before = $self->_snapshot;
    my $count  = $code->();
    my $after  = $self->_snapshot;
    for my $key ( @{ $self->{keys} } ) {
        $self->{origin}{$key} = $where if $before->{$key} ne $after->{$key};
    }
    return $count;
}

sub _read_file {
    my ($path) = @_;
    open my $fh, '<:raw', $path
        or Math::RiceMath::Pressure::Error->throw( kind => 'BadSyntax', reason => "cannot read: $!", path => $path );
    local $/ = undef;
    my $text = <$fh>;
    close $fh or Carp::croak("close $path: $!");
    return $text;
}

sub apply_yaml {
    my ( $self, $text, $path ) = @_;
    return $self->_tracked( defined $path ? "file $path" : 'text', sub { $self->_apply_text( 'settings_apply_yaml', $text, $path ) } );
}

sub apply_env_text {
    my ( $self, $text, $path ) = @_;
    return $self->_tracked( defined $path ? "file $path" : 'text', sub { $self->_apply_text( 'settings_apply_env_text', $text, $path ) } );
}

sub apply_file {
    my ( $self, $path ) = @_;
    my $text = _read_file($path);
    return $path =~ /\.env\z/ ? $self->apply_env_text( $text, $path ) : $self->apply_yaml( $text, $path );
}

sub apply_env {
    my ( $self, $env ) = @_;
    $env //= \%ENV;
    my $count = 0;
    for my $name ( sort grep { index( $_, $PREFIX ) == 0 } keys %{$env} ) {
        my $nb = _bytes($name);
        my $vb = _bytes( $env->{$name} );
        my ($np) = scalar_to_buffer($nb);
        my ($vp) = scalar_to_buffer($vb);
        my $flag = "\0" x 4;
        my ($fp) = scalar_to_buffer($flag);
        my ( $code, $detail ) = _call(
            'settings_apply_env_var', [ 'opaque', 'opaque', 'size_t', 'opaque', 'size_t', 'opaque' ],
            $self->{block}, $np, length $nb, $vp, length $vb, $fp );
        $self->_check( $code, $detail, argument => $name );
        $count++ if unpack 'l', $flag;
    }
    return $count;
}

sub from_file {
    my ( $class, $path ) = @_;
    my $self = $class->new;
    $self->apply_file($path);
    return $self;
}

sub from_env {
    my ( $class, $env ) = @_;
    my $self = $class->new;
    $self->_tracked( 'environment', sub { $self->apply_env($env) } );
    return $self;
}

sub get {
    my ( $self, $key ) = @_;
    my $kb = _bytes($key);
    my ($kp) = scalar_to_buffer($kb);
    my $out = "\0" x 16;
    my ($op) = scalar_to_buffer($out);
    my ( $code, $detail ) = _call( 'settings_get', [ 'opaque', 'opaque', 'size_t', 'opaque' ], $self->{block}, $kp, length $kb, $op );
    $self->_check( $code, $detail, argument => $key );
    my ( $value, $std_dev ) = unpack 'd d', $out;
    return { value => $value, std_dev => $std_dev };
}

# set($key, $number), set($key, [$number, $std_dev]), set($key, {num => N, den => D}) or set($key, 'set name')
sub set {
    my ( $self, $key, $value ) = @_;
    my $kb = _bytes($key);
    my ($kp) = scalar_to_buffer($kb);
    my ( $code, $detail );
    if ( ref $value eq 'HASH' ) {
        ( $code, $detail ) = _call( 'settings_set_fraction', [ 'opaque', 'opaque', 'size_t', 'sint64', 'sint64' ],
            $self->{block}, $kp, length $kb, $value->{num}, $value->{den} );
    }
    elsif ( !ref $value && defined $value && !looks_like_number($value) ) {
        my $nb = _bytes($value);
        my ($np) = scalar_to_buffer($nb);
        ( $code, $detail ) = _call( 'settings_set_named', [ 'opaque', 'opaque', 'size_t', 'opaque', 'size_t' ],
            $self->{block}, $kp, length $kb, $np, length $nb );
    }
    else {
        my ( $v, $sd ) = ref $value eq 'ARRAY' ? @{$value} : ( $value, 0 );
        ( $code, $detail ) = _call( 'settings_set', [ 'opaque', 'opaque', 'size_t', 'double', 'double' ],
            $self->{block}, $kp, length $kb, $v // 'nan', $sd // 0 );
    }
    $self->_check( $code, $detail, argument => $key );
    $self->{origin}{$key} = 'program';
    return $self;
}

sub yaml {
    my ($self) = @_;
    return $self->_text_field( 'settings_yaml', [ 'opaque', 'opaque', 'size_t', 'opaque' ], $self->{block} );
}

sub fingerprint {
    my ($self) = @_;
    my $out = "\0" x 8;
    my ($op) = scalar_to_buffer($out);
    my ( $code, $detail ) = _call( 'settings_fingerprint', [ 'opaque', 'opaque' ], $self->{block}, $op );
    $self->_check( $code, $detail );
    return unpack 'Q', $out;
}

sub validate {
    my ($self) = @_;
    my ( $code, $detail ) = _call( 'settings_validate', ['opaque'], $self->{block} );
    return $self->_check( $code, $detail );
}

sub copy {
    my ($self) = @_;
    my $other = ref($self)->new;
    _put_block( $other, _block_bytes($self) );
    $other->{origin} = { %{ $self->{origin} } };
    return $other;
}

# Reads and writes the aligned block through the offset into the raw scalar.
sub _offset {
    my ($self) = @_;
    my ($ptr) = scalar_to_buffer( $self->{raw} );
    return $self->{block} - $ptr;
}

sub _block_bytes {
    my ($self) = @_;
    return substr $self->{raw}, _offset($self), $self->{size};
}

sub _put_block {
    my ( $self, $bytes ) = @_;
    substr( $self->{raw}, _offset($self), $self->{size}, $bytes );
    return 1;
}

# The values, standard deviations, units, citations and sources as a hash, or as text.
sub describe {
    my ( $self, %opt ) = @_;
    my %table;
    my @order = @{ $self->{keys} };
    for my $i ( 0 .. $#order ) {
        my $key = $order[$i];
        my $m   = $self->get($key);
        $table{$key} = {
            value    => $m->{value},
            std_dev  => $m->{std_dev},
            unit     => $self->_info( $i, 1 ),
            citation => $self->_info( $i, 2 ),
            source   => $self->{origin}{$key},
        };
    }
    return \%table if $opt{as_hash};
    my $text = q{};
    for my $key (@order) {
        my $e = $table{$key};
        $text .= "$key = $e->{value} (standard deviation $e->{std_dev}) $e->{unit}\n";
        $text .= "  citation: $e->{citation}\n  from: $e->{source}\n";
    }
    return $text;
}

1;
