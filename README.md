# opentera-webrtc-ros

欢迎使用 opentera-webrtc-ros 项目。该项目的目标是通过封装在 [opentera-webrtc](https://github.com/introlab/opentera-webrtc) 中的 Google WebRTC 库，提供有用的 ROS 节点来流式传输音频/视频/数据。封装代码使用 C++ 和 Python 编写，目前兼容 ROS2 (Humble)。ROS1 (Noetic) 的支持位于 [`ros1`](https://github.com/introlab/opentera-webrtc-ros/tree/ros1) 分支。我们使用 opentera-webrtc 提供的[信令服务器](https://github.com/introlab/opentera-webrtc/tree/main/signaling-server)实现。

以下是项目的关键功能：

* [ROS 消息](opentera_webrtc_ros_msgs) 增加与 ROS 和 [OpenTera 协议缓冲区协议](https://github.com/introlab/opentera_messages) 的兼容性，后者用于 [opentera-teleop-service](https://github.com/introlab/opentera-teleop-service)。

* [ROS 流媒体节点](opentera_webrtc_ros/README.md) 能够发送/接收来自 WebRTC 流的音频、视频和数据。

* 使用 [opentera-webrtc-teleop-frontend](https://github.com/introlab/opentera-webrtc-teleop-frontend) 进行遥操作，通过 WebRTC 数据通道以 JSON 格式发送和接收机器人指令。我们希望将来能与 [rosbridge_suite](https://github.com/RobotWebTools/rosbridge_suite) 兼容。

* 基于地图的 2D/3D 遥操作，使用 [RTAB-Map ROS](https://github.com/introlab/rtabmap_ros)。生成的楼层地图目前以 2D 图像的形式进行流式传输，通过 [map_image_generator](map_image_generator) 节点实现。

* 使用 [ODAS ROS](https://github.com/introlab/odas_ros) 进行声源定位/跟踪/分离。

* 使用 Gazebo 模拟机器人的[独立演示](opentera_webrtc_demos/README.md)。

* [机器人端前端 (Qt)](opentera_webrtc_robot_gui/README.md)，用于显示呼叫信息和远程用户交互。

* [OpenTera 客户端](opentera_client_ros/README.md) 基本实现，作为一个已连接的"设备"，可以接收来自 OpenTera 微服务云端的呼叫。在 [opentera-teleop-service](https://github.com/introlab/opentera-teleop-service) 项目中提供了可用的原型 Web 服务（门户）。

> 注意：本项目仍在开发中。欢迎任何贡献或建议。请使用 GitHub 的 [Issues](https://github.com/introlab/opentera-webrtc-ros/issues) 系统提出问题或Bug报告。

## 许可证

默认情况下，libwebrtc 使用非自由编解码器进行构建。参见 [opentera-webrtc](https://github.com/introlab/opentera-webrtc#license) 以不使用它们进行构建。

本项目使用以下许可证：

* [Apache License, Version 2.0](LICENSE)

## 作者

* Cédric Godin (@godced)
* Marc-Antoine Maheux (@mamaheux)
* Dominic Létourneau (@doumdi)
* Gabriel Lauzier (@G-Lauz)
* Jérémie Bourque (@JeremieBourque1)
* Philippe Warren (@philippewarren)
* Ian-Mathieu Joly (@joli-1801)

## 运行演示
## 使用 Docker 运行（推荐）

最简单的方式是使用 Docker 启动，无需安装 ROS2 环境：

```bash
# 构建镜像（首次约需 15-30 分钟）
docker compose build

# 启动 Standalone 演示（信令服务器 + 机器人仿真 + 前端）
docker compose up demo

# 然后浏览器打开：
# http://localhost:8080/index.html#/user?name=dev&pwd=abc&robot=BEAM
```

详见 [Docker 启动文档](opentera_webrtc_demos/README_Docker.md)。

请参阅 [opentera_webrtc_demos 软件包](opentera_webrtc_demos/README.md)。


## 依赖项 / 要求

本流程针对使用 ROS2 Humble 的 Ubuntu 22.04 编写。我们假设 ROS 已经安装。如果没有，请先遵循 [ROS2 Humble 安装指南](https://docs.ros.org/en/humble/Installation/Ubuntu-Install-Debians.html)。需要比 Ubuntu 22.04 默认版本更新的 CMake。如果安装的 CMake 版本为 3.22，请遵循 [CMake 安装指南](https://apt.kitware.com/)。还必须安装以下软件包：

```bash
# 工具
sudo apt install unzip rsync ros-dev-tools

# opentera-webrtc-ros 软件包
sudo apt install ros-humble-camera-info-manager ros-humble-rtabmap-ros ros-humble-rqt-tf-tree ros-humble-turtlebot3-gazebo ros-humble-turtlebot3-description ros-humble-turtlebot3-navigation2 ros-humble-joint-state-publisher-gui

# protobuf
sudo apt install libprotobuf-dev protobuf-compiler python3-protobuf

# python 依赖
sudo apt install python3-pip portaudio19-dev

# nodejs 依赖
sudo apt install nodejs npm

# audio_utils 软件包
sudo apt install cmake build-essential gfortran texinfo libasound2-dev libpulse-dev 'libgfortran-*-dev'

# odas_ros 软件包
sudo apt install libfftw3-dev libconfig-dev

# 硬件加速的 gstreamer
sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libgstreamer-plugins-good1.0-dev libgstreamer-plugins-bad1.0-dev gstreamer1.0-plugins-base gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-libav gstreamer1.0-tools

# qt 子模块
sudo apt install libqt5charts5-dev
```

## 安装

### 1 - 创建 colcon 工作空间（如果尚未创建）

```bash
# 创建工作空间
mkdir -p ~/teleop_ws/src
```

### 2 - 获取所有必需的 ROS 软件包

```bash
cd ~/teleop_ws/src
# cv_camera
git clone https://github.com/Kapernikov/cv_camera.git
# audio_utils
git clone https://github.com/introlab/audio_utils.git --recurse-submodules
# odas_ros
git clone https://github.com/introlab/odas_ros.git --recurse-submodules
# opentera-webrtc-ros
git clone https://github.com/introlab/opentera-webrtc-ros.git --recurse-submodules
```

### 3 - 安装 Python 依赖

```bash
cd ~/teleop_ws/src/opentera-webrtc-ros/opentera_client_ros
python3 -m pip install -r requirements.txt
cd ~/teleop_ws/src/opentera-webrtc-ros/opentera_webrtc_ros
python3 -m pip install -r requirements.txt
cd ~/teleop_ws/src/opentera-webrtc-ros/opentera_webrtc_ros/opentera-webrtc
python3 -m pip install -r requirements.txt
```

### 4 - 构建所有 ROS 软件包

```bash
cd ~/teleop_ws
colcon build --symlink-install --cmake-args -DPYTHON_EXECUTABLE=/usr/bin/python3 -DCMAKE_BUILD_TYPE=Debug --no-warn-unused-cli
```



## 赞助

![IntRoLab](https://introlab.3it.usherbrooke.ca/IntRoLab.png)

[IntRoLab - 智能 / 交互 / 集成 / 跨学科机器人实验室](https://introlab.3it.usherbrooke.ca)
