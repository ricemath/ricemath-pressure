"""Unit and citation of each setting. Written by tools/gen_python_describe.py from spec/constants.tsv. Do not edit."""

from __future__ import annotations

# set name -> key (group.field) -> (unit, citation)
SETS: dict[str, dict[str, tuple[str, str]]] = {
    'codata2022': {
        'constants.gravitational_constant': ('m^3 kg^-1 s^-2', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII'),
        'constants.speed_of_light': ('m s^-1', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII'),
        'constants.planck_constant': ('J s', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII'),
        'constants.boltzmann_constant': ('J K^-1', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII'),
        'constants.elementary_charge': ('C', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII'),
        'constants.stefan_boltzmann_constant': ('W m^-2 K^-4', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII'),
    },
}
