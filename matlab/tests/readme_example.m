% The example of matlab/README.md. The gate compares its output with readme_example.expected.
more off
t = ricemath.pressure.cylinder_thickness_hoop(5e6, 0.5, 1.4e8, 0.85);
printf('wall thickness: %.6f m\n', t);
[t, u] = ricemath.pressure.cylinder_thickness_hoop(5e6, 0.5, 1.4e8, 0.85, 'StdDev', [5e4 0.005 2e6 0]);
printf('with uncertainty: %.6f m, standard deviation %.6f m\n', u.value, u.std_dev);
try
    ricemath.pressure.cylinder_thickness_hoop(-1, 0.5, 1.4e8, 0.85);
catch err
    printf('%s\n%s\n', err.identifier, err.message);
end
