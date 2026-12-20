# 基础镜像
FROM eclipse-temurin:25-jre
WORKDIR /

# 作者
LABEL org.opencontainers.image.authors="cc"

# 配置
ENV PARAMS=""

# 时区
ENV TZ=PRC
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

# 添加应用
COPY target/${artifactId}.jar /app.jar

## 在镜像运行为容器后执行的命令
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /app.jar $PARAMS \"$@\"", "--"]
