# Build

```bash
cmake -B build
cmake --build build

# Build in Release mode (optimizations enabled)
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release

# Parallel build
cmake --build build -j

# Clean first
cmake --build build --clean-first
```
