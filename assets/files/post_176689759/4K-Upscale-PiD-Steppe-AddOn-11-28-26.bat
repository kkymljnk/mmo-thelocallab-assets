@echo off
setlocal EnableDelayedExpansion

REM This add-on goes in your ComfyUI_windows_portable folder (next to python_embeded and the ComfyUI folder)
cd /d "%~dp0"
if not exist "python_embeded\python.exe" (
    echo python_embeded not found. Put this file in your ComfyUI_windows_portable folder and run it again.
    goto end
)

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

REM Step 3: Clone the custom nodes repository
REM Packs you already have are kept: older ones are moved up to the version checked on 11-28-26, newer ones are left as they are
echo Cloning custom nodes...
if not exist "ComfyUI\custom_nodes\ComfyUI-Manager" git clone https://github.com/ltdrdata/ComfyUI-Manager.git "ComfyUI\custom_nodes\ComfyUI-Manager"
call :addnode https://github.com/rgthree/rgthree-comfy.git rgthree-comfy bc48c6aaeca87bedbc14245d89f9bc6be37a630e
call :addnode https://github.com/kijai/ComfyUI-KJNodes.git ComfyUI-KJNodes 3775437db9f8ab0cca54d1afc79d589a9a27feb7
REM Steppe goes by another folder name when it came from the Manager's registry: use the folder you already have
set "STEPPEDIR=ComfyUI-Steppe"
if exist "ComfyUI\custom_nodes\steppe" set "STEPPEDIR=steppe"
call :addnode https://github.com/TensorForger/ComfyUI-Steppe.git %STEPPEDIR% df0ab4ba218e5b7509a6c30ecf0db55a0b17ab83

REM Step 4: Install requirements (node requirements only: your torch is not touched)
echo Installing requirements...
.\python_embeded\python.exe -m pip install -r .\ComfyUI\custom_nodes\ComfyUI-Manager\requirements.txt
.\python_embeded\python.exe -m pip install -r .\ComfyUI\custom_nodes\ComfyUI-KJNodes\requirements.txt
REM KJNodes brings color-matcher, which its Color Match node needs
REM Steppe only lists safetensors and huggingface_hub, rgthree lists nothing: ComfyUI already has them

REM Step 5: Any workflow .json placed next to this add-on is added to the Workflows sidebar (your torch is not touched)
echo Adding the workflow...
if not exist "ComfyUI\user\default\workflows" mkdir "ComfyUI\user\default\workflows"
for %%F in ("%~dp0*.json") do copy /Y "%%F" "ComfyUI\user\default\workflows\" >nul


REM ======== Model download menu ========
echo.
echo ============================================================
echo   4K Upscale PiD + Steppe - Model Download Options
echo ============================================================
echo   Files you already have are kept and not downloaded again.
echo.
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

REM --- PiD 4x model and its Gemma 2 text encoder (A); models\unet and models\clip count too ---
if !MODELOPT!==2 goto skip_pid
if not exist "ComfyUI\models\diffusion_models\pid_1.5_flux2_1024_to_4096_4step_int8_convrot.safetensors" if not exist "ComfyUI\models\unet\pid_1.5_flux2_1024_to_4096_4step_int8_convrot.safetensors" curl -f -k -L -o ComfyUI\models\diffusion_models\pid_1.5_flux2_1024_to_4096_4step_int8_convrot.safetensors "https://huggingface.co/Comfy-Org/PixelDiT/resolve/main/diffusion_models/pid_1.5_flux2_1024_to_4096_4step_int8_convrot.safetensors?download=true"
if not exist "ComfyUI\models\text_encoders\gemma_2_2b_it_elm_fp8_scaled.safetensors" if not exist "ComfyUI\models\clip\gemma_2_2b_it_elm_fp8_scaled.safetensors" curl -f -k -L -o ComfyUI\models\text_encoders\gemma_2_2b_it_elm_fp8_scaled.safetensors "https://huggingface.co/Comfy-Org/PixelDiT/resolve/main/text_encoders/gemma_2_2b_it_elm_fp8_scaled.safetensors?download=true"
:skip_pid

:post_models
REM Brings the PiD core nodes and comfy-kitchen up to date (it never changes torch)
cd update
REM call + nopause: come back here afterwards and skip the updater's own pause
call .\update_comfyui.bat nopause
cd ..

REM The int8 PiD model gets ComfyUI's fast CUDA kernels only with PyTorch for CUDA 13: check only, your torch is not changed
.\python_embeded\python.exe -c "import sys, torch; v = torch.version.cuda or '0'; sys.exit(0 if int(v.split('.')[0]) >= 13 else 1)" >nul 2>nul
if !errorlevel! neq 0 (
    echo.
    echo NOTE: this ComfyUI does not run PyTorch for CUDA 13, so ComfyUI turns its fast CUDA kernels off.
    echo The int8 PiD model still runs, on plain PyTorch code, but can be slower. CUDA 13 needs an NVIDIA
    echo driver 580 or newer. The full installer sets up a ComfyUI portable that has it.
)

echo.
echo Setup complete
echo Start ComfyUI with run_nvidia_gpu.bat and open "4K-Upscale-PiD-Steppe-11-27-26" from the Workflows sidebar.
echo (This add-on leaves your torch alone.)
echo.
echo OPTIONAL: PyTorch for CUDA 13 is not required for this workflow, but it runs it faster.
echo CUDA 13 needs an NVIDIA graphics driver 580 or newer (nvidia.com/drivers or the NVIDIA app).

:end
REM Keep the window open
pause
goto :eof

REM ======== Add one custom node pack: git URL, folder in custom_nodes, tested commit ========
:addnode
set "NODEDIR=ComfyUI\custom_nodes\%~2"
if not exist "!NODEDIR!" (
    git clone %1 "!NODEDIR!"
    git -C "!NODEDIR!" checkout -q %3
) else if exist "!NODEDIR!\.git" (
    git -C "!NODEDIR!" fetch -q
    git -C "!NODEDIR!" merge-base --is-ancestor %3 HEAD 2>nul || git -C "!NODEDIR!" checkout -q %3
) else (
    echo %~2 was not installed with git, so it is left as it is. If a node shows as missing, update it in the Manager.
)
goto :eof
