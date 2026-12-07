FROM osrf/ros:humble-desktop

ARG DEBIAN_FRONTEND=noninteractive

# 系统依赖
RUN apt-get update && apt-get install -y --no-install-recommends \
    unzip rsync ros-dev-tools \
    ros-humble-camera-info-manager \
    ros-humble-rtabmap-ros \
    ros-humble-rqt-tf-tree \
    ros-humble-turtlebot3-gazebo \
    ros-humble-turtlebot3-description \
    ros-humble-turtlebot3-navigation2 \
    ros-humble-joint-state-publisher-gui \
    libprotobuf-dev protobuf-compiler python3-protobuf \
    python3-pip portaudio19-dev \
    nodejs npm \
    cmake build-essential gfortran texinfo \
    libasound2-dev libpulse-dev libgfortran-12-dev \
    libfftw3-dev libconfig-dev \
    libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
    libgstreamer-plugins-good1.0-dev libgstreamer-plugins-bad1.0-dev \
    gstreamer1.0-plugins-base gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly \
    gstreamer1.0-libav gstreamer1.0-tools \
    libqt5charts5-dev \
    wget curl git ca-certificates gnupg \
    && rm -rf /var/lib/apt/lists/*

# 安装 Node.js 16（Ubuntu 22.04 默认 v12 与 opentera-webrtc-web-client 的 webpack 5 不兼容）
RUN ARCH=$(uname -m) && case "$ARCH" in \
        x86_64) NODE_ARCH=x64 ;; \
        aarch64) NODE_ARCH=arm64 ;; \
        *) echo "Unsupported arch: $ARCH" && exit 1 ;; \
    esac \
    && curl -fsSL "https://nodejs.org/dist/v16.20.2/node-v16.20.2-linux-${NODE_ARCH}.tar.xz" \
    | tar -xJ -C /usr/local --strip-components=1

# 安装 opentera-webrtc 编译与运行时 Python 依赖
RUN pip3 install --no-cache-dir \
    sphinx==6.1.3 \
    pybind11-stubgen==0.12.0 \
    build==0.10.0 \
    aiohttp==3.9.4 \
    aiohttp_index==0.1 \
    pyaudio \
    numpy \
    ruamel.yaml \
    PyQt5 \
    transforms3d

# 创建 ROS 工作空间并拉取外部 ROS 依赖（audio_utils_msgs 与 odas_ros，供 map_image_generator 使用）
RUN mkdir -p /workspace/src \
    && git clone --depth 1 --branch ros2 https://github.com/introlab/audio_utils.git /workspace/src/audio_utils \
    && rm -rf /workspace/src/audio_utils/audio_utils \
    && git clone --depth 1 --branch ros2 --recurse-submodules https://github.com/introlab/odas_ros.git /workspace/src/odas_ros
# 复制 ROS 包
COPY opentera_webrtc_demos/ /workspace/src/opentera_webrtc_demos/
COPY opentera_webrtc_ros/ /workspace/src/opentera_webrtc_ros/
COPY opentera_webrtc_ros_msgs/ /workspace/src/opentera_webrtc_ros_msgs/
COPY face_cropping/ /workspace/src/face_cropping/
COPY turtlebot3_beam_description/ /workspace/src/turtlebot3_beam_description/
COPY opentera_webrtc_robot_gui/ /workspace/src/opentera_webrtc_robot_gui/
COPY opentera_client_ros/ /workspace/src/opentera_client_ros/
COPY opentera_protobuf_messages/ /workspace/src/opentera_protobuf_messages/
COPY map_image_generator/ /workspace/src/map_image_generator/

# 应用前端无摄像头降级补丁，并本地打包 opentera-webrtc-web-client 安装依赖（避免 gitpkg.now.sh 402 失败）
RUN patch -d /workspace/src/opentera_webrtc_demos/opentera-webrtc-teleop-frontend -p1 < /workspace/src/opentera_webrtc_demos/teleop-vue-no-camera.patch \
    && rm -rf /workspace/src/opentera_webrtc_demos/opentera-webrtc-teleop-frontend/teleop-vue/node_modules \
    && cp -r /workspace/src/opentera_webrtc_ros/opentera-webrtc/opentera-webrtc-web-client /tmp/wc \
    && cd /tmp/wc \
    && npm install --no-audit --no-fund \
    && node -e 'const fs=require("fs");const p=JSON.parse(fs.readFileSync("package.json","utf8"));p.main="lib/openteraWebrtcWebClient.js";fs.writeFileSync("package.json",JSON.stringify(p,null,2)+"\n");' \
    && npm pack \
    && cd /workspace/src/opentera_webrtc_demos/opentera-webrtc-teleop-frontend/teleop-vue \
    && npm install @smartweb/vue-flash-message@1.0.0-alpha.12 /tmp/wc/opentera-webrtc-web-client-1.0.0.tgz --no-audit --no-fund

# 构建工作空间并全局安装生成的 opentera_webrtc Python 包（含 opentera-signaling-server）
WORKDIR /workspace
RUN bash -c 'set -e; \
    source /opt/ros/humble/setup.bash; \
    MAKEFLAGS=-j2 colcon build --executor sequential --symlink-install --cmake-args \
        -DPYTHON_EXECUTABLE=/usr/bin/python3 \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF \
        --no-warn-unused-cli; \
    find /workspace/build/opentera_webrtc_ros -path "*/dist/*.whl" -exec pip3 install --no-deps --no-index --no-cache-dir {} +; \
    rm -rf /tmp/wc'

# 创建启动脚本
RUN echo '#!/bin/bash\nsource /workspace/install/setup.bash\nexec "$@"' > /entrypoint.sh \
    && chmod +x /entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]
