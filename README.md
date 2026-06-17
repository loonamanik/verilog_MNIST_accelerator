# 8-Bit Quantized MNIST Hardware Accelerator

This repository contains a fully custom, cycle-accurate hardware neural network built in Verilog, designed to recognize handwritten digits from the MNIST dataset. The model was initially trained in PyTorch, quantized to an 8-bit fixed-point format (Q1.7), and successfully implemented and verified as a hardware datapath.

## 📂 Project Structure

* **`neural_nw.ipynb`**: The PyTorch training, quantization, and weight-export script.
* **`test_image.mem`**: Normalized, 8-bit quantized image data formatted for Verilog testbench ingestion.
* **`verilog_headers/`**: Contains the exported Q1.7 weights and biases loaded directly into the hardware registers.
* **`srcs/`**: Verilog source files defining the Neural Network, Layer Controllers, MAC units, ReLU, and ArgMax blocks.
* **`testbench/`**: Contains the verification environment that streams `test_image.mem` into the datapath and validates cycle-accurate execution.
* **`images/`**: Verification waveforms and architecture diagrams demonstrating correct hardware inference.

## 🔬 Hardware Verification & Waveforms

The hardware execution perfectly matches the PyTorch software model. Below are key verification milestones captured during simulation:

* **Complete Inference**: Final digit prediction natively computed by the Verilog datapath.
  *(See: `images/nn_out.png`)*
* **Datapath & MAC Operations**: Cycle-accurate accumulation and fixed-point shifting.
  *(See: `images/layer1_datapath.png`, `images/mac_unit_out.png`)*
* **Neuron Processing**: State machine transitions processing all 784 pixels per neuron. 
  *(See: `images/nn_out_neuron0_done.png`, `images/nn_out_layer1_end.png`)*
* **Activation & Classification**: Hardware ReLU zeroing negative activations and ArgMax selecting the highest Logit. 
  *(See: `images/relu_out.png`, `images/argmax_out.png`)*
* **RTL Hierarchy**: The complete structural module instantiation. 
  *(See: `images/final_source_hierarchy.png`)*

## 🚀 How It Works
1. **Normalization & Feed**: The testbench loops a normalized 784-byte array (`test_image.mem`) exactly 64 times to feed the Layer 1 hidden neurons sequentially.
2. **Layer 1 (Hidden)**: 64 Neurons compute fixed-point multiply-accumulate (MAC) operations, shifted by 14 bits to maintain Q1.7 formatting, followed by a ReLU activation.
3. **Layer 2 (Output)**: 10 Neurons process the Layer 1 buffer to generate the final logits.
4. **ArgMax**: A combinational tree evaluates the 10 final scores to output the highest confidence `prediction[3:0]`.