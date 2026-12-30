$location = "swedencentral"
$rgName = "mate-azure-task-19"
$acrName = "swedenpersonalprojectidk"
$planName = "todoapp-plan"
$webAppName = "todoapp-shpak"

New-AzResourceGroup `
    -Name $rgName `
    -Location $location

New-AzContainerRegistry `
    -ResourceGroupName $rgName `
    -Name $acrName `
    -Location $location `
    -Sku Basic

# Build and push the Docker image to ACR
docker build --platform linux/amd64 -t "$acrName.azurecr.io/todoapp:v1" ./app
Connect-AzContainerRegistry -Name $acrName
docker push "$acrName.azurecr.io/todoapp:v1"

New-AzAppServicePlan `
    -ResourceGroupName $rgName `
    -Name $planName `
    -Location $location `
    -Tier Basic `
    -WorkerSize Small `
    -Linux

New-AzWebApp `
    -ResourceGroupName $rgName `
    -Name $webAppName `
    -Location $location `
    -AppServicePlan $planName `
    -ContainerImageName "$acrName.azurecr.io/todoapp:v1"

# Enable ACR admin authentication
Update-AzContainerRegistry `
    -ResourceGroupName $rgName `
    -Name $acrName `
    -EnableAdminUser

$acrCredentials = Get-AzContainerRegistryCredential `
    -ResourceGroupName $rgName `
    -Name $acrName

# Configure the container port and registry authentication
Set-AzWebApp `
    -ResourceGroupName $rgName `
    -Name $webAppName `
    -AppSettings @{
        "WEBSITES_PORT" = "8000"
        "DOCKER_REGISTRY_SERVER_URL" = "https://$acrName.azurecr.io"
        "DOCKER_REGISTRY_SERVER_USERNAME" = $acrCredentials.Username
        "DOCKER_REGISTRY_SERVER_PASSWORD" = $acrCredentials.Password
    }

# Wait for the application to start
Start-Sleep -Seconds 120

# Check application availability
$response = Invoke-WebRequest -Uri "https://$webAppName.azurewebsites.net"

Write-Host "HTTP Status: $($response.StatusCode)"