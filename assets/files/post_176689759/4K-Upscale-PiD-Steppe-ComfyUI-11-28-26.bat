@echo off
setlocal EnableDelayedExpansion

REM Run from the folder this installer is in
cd /d "%~dp0"

REM Check if Git is installed
where git >nul 2>nul
if !errorlevel! neq 0 (
    echo Git not found. Downloading and installing...
    
    REM Download Git installer
    curl -k -L -o git-installer.exe "https://github.com/git-for-windows/git/releases/download/v2.44.0.windows.1/Git-2.44.0-64-bit.exe"
    
    if !errorlevel! neq 0 (
        echo Error downloading Git. Please check your internet connection and try again.
        goto end
    )
    
    REM Install Git silently
    git-installer.exe /VERYSILENT /NORESTART
    
    if !errorlevel! neq 0 (
        echo Error installing Git. Please try installing it manually.
        goto end
    )
    
    echo Git installed successfully.
    
    REM Delete the installer
    del git-installer.exe
    
    REM Add Git to the current PATH
    set "PATH=%PATH%;C:\Program Files\Git\cmd"
)

REM Check if 7-Zip is installed
if not exist "C:\Program Files\7-Zip\7z.exe" (
    echo 7-Zip not found. Downloading and installing...
    
    REM Download 7-Zip
    curl -k -L -o 7z2301-x64.exe https://www.7-zip.org/a/7z2301-x64.exe
    
    if !errorlevel! neq 0 (
        echo Error downloading 7-Zip. Please check your internet connection and try again.
        goto end
    )
    
    REM Install 7-Zip silently
    7z2301-x64.exe /S
    
    if !errorlevel! neq 0 (
        echo Error installing 7-Zip. Please try installing it manually.
        goto end
    )
    
    echo 7-Zip installed successfully.
    
    REM Delete the installer
    del 7z2301-x64.exe
)

REM Step 1: Download ComfyUI 7zip file
echo Downloading latest ComfyUI release...
REM Get the latest release URL using GitHub API
curl -k -L -o ComfyUI_windows_portable_nvidia.7z https://github.com/comfyanonymous/ComfyUI/releases/latest/download/ComfyUI_windows_portable_nvidia.7z


if !errorlevel! neq 0 (
    echo Error downloading ComfyUI. Please check your internet connection and try again.
    goto end
)

echo Download completed successfully.

REM Step 2: Extract the downloaded file using 7-Zip
echo Extracting ComfyUI...
"C:\Program Files\7-Zip\7z.exe" x ComfyUI_windows_portable_nvidia.7z

if !errorlevel! neq 0 (
    echo Error extracting the file. The file may be corrupted.
) else (
    echo Extraction completed successfully.
)


REM Step 3: Clone the custom nodes repository
echo Cloning custom nodes...
git clone https://github.com/ltdrdata/ComfyUI-Manager.git "ComfyUI_windows_portable\ComfyUI\custom_nodes\ComfyUI-Manager"
git clone https://github.com/rgthree/rgthree-comfy.git "ComfyUI_windows_portable\ComfyUI\custom_nodes\rgthree-comfy"
git clone https://github.com/kijai/ComfyUI-KJNodes.git "ComfyUI_windows_portable\ComfyUI\custom_nodes\ComfyUI-KJNodes"
git clone https://github.com/TensorForger/ComfyUI-Steppe.git "ComfyUI_windows_portable\ComfyUI\custom_nodes\ComfyUI-Steppe"

REM Custom nodes at the versions checked on 11-28-26 (the Manager stays on its latest, as before)
git -C "ComfyUI_windows_portable\ComfyUI\custom_nodes\rgthree-comfy" checkout -q bc48c6aaeca87bedbc14245d89f9bc6be37a630e
git -C "ComfyUI_windows_portable\ComfyUI\custom_nodes\ComfyUI-KJNodes" checkout -q 3775437db9f8ab0cca54d1afc79d589a9a27feb7
git -C "ComfyUI_windows_portable\ComfyUI\custom_nodes\ComfyUI-Steppe" checkout -q df0ab4ba218e5b7509a6c30ecf0db55a0b17ab83


if !errorlevel! neq 0 (
    echo Error cloning the custom nodes repositories. Please check your internet connection and ensure git is installed.
) else (
    echo Custom nodes cloned successfully.
)

REM Step 4: Install requirements
cd ComfyUI_windows_portable
echo Installing requirements...
.\python_embeded\python.exe -m pip install -r .\ComfyUI\custom_nodes\ComfyUI-Manager\requirements.txt
.\python_embeded\python.exe -m pip install -r .\ComfyUI\custom_nodes\ComfyUI-KJNodes\requirements.txt
REM KJNodes brings color-matcher, which its Color Match node needs
REM Steppe only lists safetensors and huggingface_hub, rgthree lists nothing: the portable already has them
REM The portable already ships PyTorch for CUDA 13, so its torch is kept as it is

REM Step 5: Any workflow .json placed next to this installer is added to the Workflows sidebar
echo Adding the workflow...
if not exist "ComfyUI\user\default\workflows" mkdir "ComfyUI\user\default\workflows"
for %%F in ("%~dp0*.json") do copy /Y "%%F" "ComfyUI\user\default\workflows\" >nul


REM ======== Model download menu ========
echo.
echo ============================================================
echo   4K Upscale PiD + Steppe - Model Download Options
echo ============================================================
echo   [A] Everything ....................... ~4.9 GB
echo        PiD 4x model (int8), Gemma 2 text encoder (fp8),
echo        FLUX.2 small VAE, Steppe 200M and Steppe 20M lite
echo   [B] Steppe only ...................... ~0.7 GB
echo        FLUX.2 small VAE, Steppe 200M and Steppe 20M lite,
echo        no PiD, whose licence is non-commercial. In the
echo        workflow switch PiD off and Steppe on before Run
echo   [S] Skip - I will download models myself
echo ============================================================
choice /C ABS /M "Choose a download option:"
set MODELOPT=!errorlevel!

if !MODELOPT!==3 (
    echo Skipping model downloads.
    goto post_models
)

echo Downloading models...

if not exist "ComfyUI\models\diffusion_models" mkdir "ComfyUI\models\diffusion_models"
if not exist "ComfyUI\models\text_encoders" mkdir "ComfyUI\models\text_encoders"
if not exist "ComfyUI\models\vae" mkdir "ComfyUI\models\vae"
if not exist "ComfyUI\models\latent_upscale_models" mkdir "ComfyUI\models\latent_upscale_models"

REM --- FLUX.2 small VAE and both Steppe upscalers (A, B) ---
if not exist "ComfyUI\models\vae\flux2-vae_small.safetensors" curl -f -k -L -o ComfyUI\models\vae\flux2-vae_small.safetensors "https://huggingface.co/Comfy-Org/MOSS-Image/resolve/main/vae/flux2-vae_small.safetensors?download=true"
if not exist "ComfyUI\models\latent_upscale_models\steppe_flux_2_200M_1step.safetensors" curl -f -k -L -o ComfyUI\models\latent_upscale_models\steppe_flux_2_200M_1step.safetensors "https://huggingface.co/TensorForger/Steppe-Flux.2/resolve/main/steppe_flux_2_200M_1step.safetensors?download=true"
if not exist "ComfyUI\models\latent_upscale_models\steppe_flux_2_20M_1step.safetensors" curl -f -k -L -o ComfyUI\models\latent_upscale_models\steppe_flux_2_20M_1step.safetensors "https://huggingface.co/TensorForger/Steppe-Flux.2/resolve/main/steppe_flux_2_20M_1step.safetensors?download=true"

REM --- PiD 4x model and its Gemma 2 text encoder (A) ---
if !MODELOPT!==2 goto skip_pid
if not exist "ComfyUI\models\diffusion_models\pid_1.5_flux2_1024_to_4096_4step_int8_convrot.safetensors" curl -f -k -L -o ComfyUI\models\diffusion_models\pid_1.5_flux2_1024_to_4096_4step_int8_convrot.safetensors "https://huggingface.co/Comfy-Org/PixelDiT/resolve/main/diffusion_models/pid_1.5_flux2_1024_to_4096_4step_int8_convrot.safetensors?download=true"
if not exist "ComfyUI\models\text_encoders\gemma_2_2b_it_elm_fp8_scaled.safetensors" curl -f -k -L -o ComfyUI\models\text_encoders\gemma_2_2b_it_elm_fp8_scaled.safetensors "https://huggingface.co/Comfy-Org/PixelDiT/resolve/main/text_encoders/gemma_2_2b_it_elm_fp8_scaled.safetensors?download=true"
:skip_pid

:post_models
cd update
REM call + nopause: come back here afterwards and skip the updater's own pause
call .\update_comfyui.bat nopause
cd ..

echo.
echo Setup complete
echo Start ComfyUI with run_nvidia_gpu.bat and open "4K-Upscale-PiD-Steppe-11-27-26" from the Workflows sidebar.
echo (It is added when it sits next to this installer.)
echo.
echo IMPORTANT: update your NVIDIA graphics driver to version 580 or newer before you start ComfyUI.
echo This workflow runs on PyTorch for CUDA 13, which needs that driver (nvidia.com/drivers or the NVIDIA app).

:end
REM Keep the window open
pause
