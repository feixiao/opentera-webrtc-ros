#include <opentera_webrtc_ros/RosAudioSource.h>
#include <rclcpp/rclcpp.hpp>

using namespace opentera;


RosAudioSource::RosAudioSource(
    rclcpp::Node& node,
    unsigned int soundCardTotalDelayMs,
    bool echoCancellation,
    bool autoGainControl,
    bool noiseSuppression,
    bool highPassFilter,
    bool stereoSwapping,
    bool transientSuppression)
    // Creating a default configuration for now, int bitsPerSample, int sampleRate, size_t numberOfChannels);
    : AudioSource(
          AudioSourceConfiguration::create(
              soundCardTotalDelayMs,
              echoCancellation,
              autoGainControl,
              noiseSuppression,
              highPassFilter,
              stereoSwapping,
              transientSuppression),
          16,
          48000,
          1),
      m_node{node}
{
}

void RosAudioSource::sendFrame(const std_msgs::msg::ByteMultiArray::ConstSharedPtr& msg)
{
    // Assumes 16-bit samples, send raw audio data
    if (msg->data.size() >= 2) {
        AudioSource::sendFrame(msg->data.data(), msg->data.size());
    }
}
