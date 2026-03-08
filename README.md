# Repello

This is a Julia package implementing the board game Repello with a
text interface.

## Status

Playable but not very polished. Opponents play randomly.

## Installation

### As a Package

Requires Julia 1.10 or later.

```julia
using Pkg
Pkg.add("https://github.com/GunnarFarneback/Repello.jl.git")
```

### As an App

Requires Julia 1.12 or later.

```julia
using Pkg
Pkg.Apps.add("https://github.com/GunnarFarneback/Repello.jl.git")
```

## Running

### In the Julia REPL:
```
using Repello
Repello.main()
```

### As an App

Assuming `$HOME/.julia/bin` is in your `PATH`, start it from your
favorite terminal as
```bash
repello
```
