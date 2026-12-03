# Docker 快速启动指南

本文档介绍如何使用 Docker 运行 opentera-webrtc-ros 项目，完成远程机器人操控的端到端测试。

## 前置条件

- [Docker](https://docs.docker.com/get-docker/) 20.10+
- [Docker Compose](https://docs.docker.com/compose/) v2.0+
- 宿主机已安装 ROS2 Humble（仅在线模式需要；单机模式无需）

## 项目架构

```
┌─────────────────────┐         WebRTC ────────┐         WebRTC ────────┐
│  浏览器 / 操控端     │  ◄────────────────────► │  信令服务器             │  ◄────────────────────► │  ROS2 机器人侧  │
│  localhost:8080      │                         │  端口 8080              │                         │  (仿真/真机)     │
└─────────────────────┘                         └─────────────────────────┘                         └─────────────────┘
```

- **信令服务器**：负责 WebSocket 协商和 WebRTC 连接建立
- **机器人侧**：通过 ROS2 节点发布视频/音频流，接收远程遥控指令
- **操控端**：浏览器打开信令服务器的 Web 前端（基于 Vue），可查看画面、发送导航指令

## 快速开始

### 1. 构建镜像

```bash
cd /path/to/opentera-webrtc-ros
docker compose build
```

首次构建约需 15-30 分钟，需要编译 ROS2 工作空间和 opentera-webrtc 库。

### 2. 启动 Standalone 模式（推荐首次使用）

Standalone 模式下，信令服务器 + 机器人仿真 + 前端全部运行在同一个容器内：

```bash
docker compose up demo
```

启动后在浏览器打开：

```
http://localhost:8080/index.html#/user?name=dev&pwd=abc&robot=BEAM
```

你将看到：
- 信令服务器终端输出
- Gazebo 机器人仿真窗口（如果启用了 `gazebo_gui:=true`）
- 浏览器中出现视频画面，可进行远程操控

### 3. 在线模式（分布式部署）

信令服务器和机器人分别运行在不同机器上：

**步骤 A：先启动信令服务器**

```bash
# 方式 1：使用预配置的 signaling 服务
docker compose up signaling

# 方式 2：单独启动信令服务器（指定端口和密码）
docker run --rm -p 8080:8080 opentera-webrtc-ros:latest \
  ros2 launch opentera_webrtc_demos opentera_signaling_server.launch.xml \
  port:=8080 password:=abc
```

**步骤 B：启动机器人侧**

编辑 `docker-compose.yml` 中 `robot` 服务的 `command` 部分，将 `<服务器IP>` 替换为信令服务器的实际 IP：

```yaml
command: >
  ros2 launch opentera_webrtc_demos demo.launch.xml is_stand_alone:=false
  signaling_server_hostname:=192.168.1.100
```

然后启动：

```bash
docker compose up robot
```

**步骤 C：操控端访问**

在浏览器中打开：

```
http://<服务器IP>:8080/index.html#/user?name=dev&pwd=abc&robot=BEAM
```

### 4. 离线模式（无 Gazebo 仿真）

仅使用摄像头，无需启动 Gazebo 仿真，启动更快：

```bash
docker compose up offline
```

## 服务参考

| 服务名 | 说明 | 是否需 Gazebo | 典型场景 |
|--------|------|:---:|------|
| `demo` | 完整演示（信令+仿真+前端） | ✅ | 本机测试 |
| `signaling` | 仅信令服务器 | ❌ | 部署信令服务器 |
| `robot` | 在线模式机器人侧 | 可选 | 连接真实机器人 |
| `offline` | 离线模式（仅摄像头） | ❌ | 快速验证 |

## 常用参数

在 `docker-compose.yml` 中可直接修改 `command` 行的参数：

```yaml
# 信令服务器相关
signaling_server_hostname: 默认 localhost
signaling_server_port:     默认 8080
signaling_server_password: 默认 abc

# 仿真相关
rviz:=true|false          # 是否启动 RViz 可视化
gazebo_gui:=true|false    # 是否启动 Gazebo GUI 窗口
rtabmap_viz:=true|false   # 是否启动 RTAB-Map 可视化

# 摄像头
camera_id:=0              # 摄像头设备号，默认 0
```

覆盖默认参数示例：

```bash
docker compose run --rm demo \
  ros2 launch opentera_webrtc_demos demo.launch.xml \
  is_stand_alone:=true \
  is_stand_alone:=true \
  gazebo_gui:=false \
  rviz:=false \
  camera_id:=1
```

## 故障排查

### 容器启动后浏览器无法访问

```bash
# 检查端口是否正确映射
docker compose ps

# 查看容器日志
docker compose logs demo

# 确认信令服务器是否正常运行
curl http://localhost:8080/
```

### Gazebo 仿真不显示画面

如果是 Linux 宿主机且需要 GUI 输出：

```bash
# 允许 X11 转发
xhost +local:docker
```

或使用无头模式：

```bash
docker compose up demo --no-gazebo
```

### 视频/音频流连接失败

- 确认浏览器已允许摄像头和麦克风权限
- 检查 `localhost:8080` 是否正确暴露在宿主机上
- 确认信令服务器密码与浏览器 URL 中 `pwd=` 参数一致

## 文件结构

```
.
├── Dockerfile              # 基础构建镜像
├── docker-compose.yml      # 服务编排
├── opentera_webrtc_demos/
│   ├── launch/
│   │   ├── demo.launch.xml              # 主启动文件
│   │   ├── demo_offline.launch.xml      # 离线模式启动文件
│   │   ├── demo_odas.launch.xml         # 带 ODAS 声源定位的启动文件
│   │   ├── demo_online.launch.xml       # 在线模式启动文件
│   │   ├── opentera_demo.launch.xml     # 完整演示启动文件
│   │   ├── opentera_signaling_server.launch.xml  # 信令服务器启动文件
│   │   └── opentera_turtlebot_sim.launch.xml     # TurtleBot 仿真启动文件
│   └── opentera-webrtc-teleop-frontend/     # Web 前端源码
│       └── teleop-vue/
│           └── dist/              # 编译后的前端文件
```

## 本地 ROS2 原生启动（非 Docker）

如果不使用 Docker，按以下步骤在宿主机原生 ROS2 环境中运行：

```bash
# 1. 加载 ROS2 环境
source ~/teleop_ws/install/setup.bash

# 2. 启动 Standalone 演示
ros2 launch opentera_webrtc_demos demo.launch.xml is_stand_alone:=true

# 3. 浏览器打开
#    http://localhost:8080/index.html#/user?name=dev&pwd=abc&robot=BEAM
```

详细依赖安装请参考 [README.md](../README.md#依赖项--要求)。
