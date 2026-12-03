FROM ros:humble-ros-base-ubuntu-jammy

ARG DEBIAN_FRONTEND=noninteractive

# 系统依赖
RUN apt-get update && apt-get install -y --no-install-recommends \
    # 工具
    unzip rsync ros-dev-tools \
    # ROS2 软件包
    ros-humble-camera-info-manager \
    ros-humble-rtabmap-ros \
    ros-humble-rqt-tf-tree \
    ros-humble-turtlebot3-gazebo \
    ros-humble-turtlebot3-description \
    ros-humble-turtlebot3-navigation2 \
    ros-humble-joint-state-publisher-gui \
    # protobuf
    libprotobuf-dev protobuf-compiler python3-protobuf \
    # python 依赖
    python3-pip portaudio19-dev \
    # nodejs 依赖
    nodejs npm \
    # audio_utils 软件包
    cmake build-essential gfortran texinfo \
    libasound2-dev libpulse-dev \
    libgfortran-12-dev \
    # odas_ros 软件包
    libfftw3-dev libconfig-dev \
    # gstreamer 硬件加速
    libgstreamer1.0-dev \
    libgstreamer-plugins-base1.0-dev \
    libgstreamer-plugins-good1.0-dev \
    libgstreamer-plugins-bad1.0-dev \
    gstreamer1.0-plugins-base \
    gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad \
    gstreamer1.0-plugins-ugly \
    gstreamer1.0-libav \
    gstreamer1.0-tools \
    # qt 子模块
    libqt5charts5-dev \
    # 其他工具
    wget curl git ca-certificates gnupg \
    && rm -rf /var/lib/apt/lists/*

# 安装新版 CMake (Kitware)
RUN wget -O /tmp/cmake.sh https://apt.kitware.com/kitware-archive-latest.jammy.deb \
    && dpkg -i /tmp/cmake.sh \
    && rm /tmp/cmake.sh \
    && apt-get update && apt-get install -y cmake \
    && rm -rf /var/lib/apt/lists/*

# 安装 opentera-webrtc 信令服务器和前端工具
RUN git clone --recursive https://github.com/introlab/opentera-webrtc.git /tmp/opentera-webrtc \
    && cd /tmp/opentera-webrtc \
    && mkdir -p build && cd build \
    && cmake -DPYTHON_EXECUTABLE=/usr/bin/python3 -DCMAKE_BUILD_TYPE=Release .. \
    && make -j$(nproc) install \
    && rm -rf /tmp/opentera-webrtc

# 创建工作空间
RUN mkdir -p /workspace/src

# 复制源码
COPY src/ /workspace/src/
COPY *.xml /workspace/src/ 2>/dev/null || true

# 克隆子模块
WORKDIR /workspace/src
RUN git config --global url."https://github.com/".insteadOf "git@github.com:" \
    && git submodule update --init --recursive 2>/dev/null || true

# 构建工作空间
WORKDIR /workspace
RUN colcon build --symlink-install --cmake-args \
        -DPYTHON_EXECUTABLE=/usr/bin/python3 \
        -DCMAKE_BUILD_TYPE=Release \
        --no-warn-unused-cli 2>&1 | tail -20

# 创建启动脚本
RUN echo '#!/bin/bash\nsource /workspace/install/setup.bash\nexec "$@"' > /entrypoint.sh \
    && chmod +x /entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]
