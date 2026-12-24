project('nexos-wayfire-plugins', 'cpp', version: '1.0', license: 'MIT', default_options: ['cpp_std=c++17', 'buildtype=release', 'warning_level=1'])
add_project_arguments('-DWLR_USE_UNSTABLE', '-DWAYFIRE_PLUGIN', '-Wno-unused-parameter', language: 'cpp')
deps = [dependency('wayfire', version: '>=0.9.0'), dependency('wf-config'), dependency('wlroots-0.18'), dependency('cairo'), dependency('pangocairo'), dependency('glesv2'), dependency('glm', required: false)]
dir = dependency('wayfire').get_variable(pkgconfig: 'plugindir')
meta = dependency('wayfire').get_variable(pkgconfig: 'metadatadir')
shared_module('nexos-decor', 'decor/decor.cpp', dependencies: deps, install: true, install_dir: dir)
shared_module('nexos-anim', 'anim/anim.cpp', 'anim/fire/fire.cpp', 'anim/fire/particle.cpp', dependencies: deps, install: true, install_dir: dir)
install_data('metadata/nexos-decor.xml', 'metadata/nexos-anim.xml', install_dir: meta)
