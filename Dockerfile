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

# 安装 opentera-webrtc 编译依赖
RUN pip3 install pybind11-stubgen

# 安装 opentera-webrtc 信令服务器和前端工具
RUN git clone --recursive https://github.com/introlab/opentera-webrtc.git /tmp/opentera-webrtc \
    && cd /tmp/opentera-webrtc \
    && mkdir -p build && cd build \
    && cmake -DPYTHON_EXECUTABLE=/usr/bin/python3 -DCMAKE_BUILD_TYPE=Release .. \
    && make -j$(nproc) install \
    && rm -rf /tmp/opentera-webrtc

# 创建 ROS 工作空间
RUN mkdir -p /workspace/src

# 复制 ROS 包
COPY opentera_webrtc_demos/ /workspace/src/opentera_webrtc_demos/
COPY opentera_webrtc_ros/ /workspace/src/opentera_webrtc_ros/
COPY opentera_webrtc_ros_msgs/ /workspace/src/opentera_webrtc_ros_msgs/
COPY face_cropping/ /workspace/src/face_cropping/
COPY turtlebot3_beam_description/ /workspace/src/turtlebot3_beam_description/
COPY opentera_webrtc_robot_gui/ /workspace/src/opentera_webrtc_robot_gui/
COPY opentera_client_ros/ /workspace/src/opentera_client_ros/
COPY opentera_protobuf_messages/ /workspace/src/opentera_protobuf_messages/

# 构建工作空间
WORKDIR /workspace
RUN colcon build --symlink-install --cmake-args \
        -DPYTHON_EXECUTABLE=/usr/bin/python3 \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF \
        --no-warn-unused-cli 2>&1 | tail -20

# 创建启动脚本
RUN echo '#!/bin/bash\nsource /workspace/install/setup.bash\nexec "$@"' > /entrypoint.sh \
    && chmod +x /entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]
